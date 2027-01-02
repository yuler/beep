package cmd

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"strings"
	"time"

	"beep/internal/cmdutil"
	"beep/internal/config"
	"beep/internal/daemon"
	"beep/internal/ui"
	"beep/internal/updater"
	"beep/internal/version"

	"github.com/spf13/cobra"
)

var (
	flagUpgradeCheck   bool
	flagUpgradeVersion string
	flagUpgradeForce   bool
	flagUpgradeRestart bool

	checkDaemonRunningFn = daemon.CheckRunning
	promptConfirmFn      = ui.PromptConfirm
	execRestartDaemonFn  = runRestartDaemonCommand
)

func newUpgradeCmd() *cobra.Command {
	cmd := &cobra.Command{
		Use:     "upgrade",
		Aliases: []string{"update"},
		Short:   fmt.Sprintf("Upgrade %s CLI to the latest version or a specific version", config.BinaryName()),
		Long: ui.Bold(ui.Cyan(fmt.Sprintf("%s upgrade", config.BinaryName()))) + fmt.Sprintf(` - Self-update the %s CLI binary in-place.

Checks GitHub Releases for new versions, downloads the platform-specific
binary archive, verifies the SHA-256 checksum, and replaces the running executable.`, config.BinaryName()),
		RunE: func(cmd *cobra.Command, args []string) error {
			return runUpgrade(cmd, args)
		},
	}

	cmd.Flags().BoolVarP(&flagUpgradeCheck, "check", "c", false, "Only check for a new version and list its changes link")
	cmd.Flags().StringVar(&flagUpgradeVersion, "version", "", "Target release version or tag to install (e.g. v0.2.2)")
	cmd.Flags().BoolVarP(&flagUpgradeForce, "force", "f", false, "Force reinstall even if already on the target version")
	cmd.Flags().BoolVar(&flagUpgradeRestart, "restart", false, "Automatically restart running background daemons after upgrade")

	return cmd
}

var upgradeCmd = newUpgradeCmd()

func runUpgrade(cmd *cobra.Command, args []string) error {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Minute)
	defer cancel()

	repo := updater.GetRepo()
	targetVer := strings.TrimSpace(flagUpgradeVersion)

	var rel *updater.ReleaseInfo
	var err error
	if targetVer == "" || strings.EqualFold(targetVer, "latest") {
		rel, err = updater.FetchLatestRelease(ctx, repo)
	} else {
		rel, err = updater.FetchReleaseByTag(ctx, repo, targetVer)
	}
	if err != nil {
		return fmt.Errorf("failed to query release: %w", err)
	}

	cur := version.Version
	cmp := updater.CompareVersions(rel.Tag, cur)
	if cmp == 0 && !flagUpgradeForce {
		fmt.Printf("Already up to date (%s)\n", cur)
		return nil
	}
	if cmp < 0 && targetVer == "" && !flagUpgradeForce {
		fmt.Printf("Already up to date (%s; latest release is %s)\n", cur, rel.Tag)
		return nil
	}

	if cmp > 0 {
		fmt.Printf("New version available: %s -> %s\n", cur, rel.Tag)
	} else {
		fmt.Printf("Target version: %s -> %s\n", cur, rel.Tag)
	}
	if u := updater.CompareURL(repo, cur, rel.Tag); u != "" {
		fmt.Printf("Changes: %s\n", u)
	} else if rel.HTMLURL != "" {
		fmt.Printf("Release: %s\n", rel.HTMLURL)
	}
	if flagUpgradeCheck {
		return nil
	}

	// Load config to check daemon and workspace
	cfg, _ := loadUpgradeConfig()
	ws := ""
	if cfg != nil {
		ws = cfg.Workspace
	}

	rep := updater.NewReporter(os.Stderr, updater.IsTerminal(os.Stderr))
	res, err := updater.Upgrade(ctx, updater.UpgradeOptions{
		TargetVersion: rel.Tag,
		Force:         flagUpgradeForce,
		Repo:          repo,
		Workspace:     ws,
		Release:       rel,
		Reporter:      rep,
	})
	if err != nil {
		return err
	}

	fmt.Printf("Upgraded %s to %s.\n", res.ExecutablePath, res.NewVersion)

	// Check if any daemon is running in this workspace
	return handlePostUpgradeDaemonRestart(cmd, res.ExecutablePath, ws)
}

func handlePostUpgradeDaemonRestart(cmd *cobra.Command, execPath, ws string) error {
	if ws == "" {
		return nil
	}

	runnerRun, runnerPid, _ := checkDaemonRunningFn(ws, daemon.ServiceRunner)
	channelRun, channelPid, _ := checkDaemonRunningFn(ws, daemon.ServiceChannel)

	if !runnerRun && !channelRun {
		return nil
	}

	var runningServices []string
	var pidList []string
	if runnerRun {
		runningServices = append(runningServices, daemon.ServiceRunner)
		pidList = append(pidList, fmt.Sprintf("runner PID %d", runnerPid))
	}
	if channelRun {
		runningServices = append(runningServices, daemon.ServiceChannel)
		pidList = append(pidList, fmt.Sprintf("channel PID %d", channelPid))
	}

	hintCmd := restartHintCommand(config.BinaryName(), runningServices)

	fmt.Println()
	fmt.Printf("%s %s (%s)\n",
		ui.Yellow("⚠"),
		ui.Bold("A background daemon is currently running:"),
		strings.Join(pidList, ", "),
	)

	shouldRestart := flagUpgradeRestart
	if !shouldRestart && cmdutil.IsInteractive(cmd) {
		prompt := fmt.Sprintf("Restart running %s daemon now?", strings.Join(runningServices, " and "))
		confirm, err := promptConfirmFn(prompt, true)
		if err != nil {
			return err
		}
		shouldRestart = confirm
	}

	if !shouldRestart {
		fmt.Printf("  Run %s to apply the new version.\n", ui.Cyan(hintCmd))
		return nil
	}

	for _, svc := range runningServices {
		args := []string{"service", "restart", svc}
		if flagWorkspace != "" {
			args = append([]string{"--workspace", flagWorkspace}, args...)
		}
		if err := execRestartDaemonFn(execPath, args); err != nil {
			fmt.Printf("  Run %s manually to apply the new version.\n", ui.Cyan(fmt.Sprintf("%s service restart %s", config.BinaryName(), svc)))
			return fmt.Errorf("failed to restart %s daemon: %w", svc, err)
		}
	}

	return nil
}

func restartHintCommand(binName string, runningServices []string) string {
	if len(runningServices) == 1 {
		return fmt.Sprintf("%s service restart %s", binName, runningServices[0])
	}
	return fmt.Sprintf("%s service restart", binName)
}

func runRestartDaemonCommand(execPath string, args []string) error {
	c := exec.Command(execPath, args...)
	c.Stdout = os.Stdout
	c.Stderr = os.Stderr
	c.Stdin = os.Stdin
	return c.Run()
}

// loadUpgradeConfig loads config for the upgrade pre-check only (daemon/workspace).
func loadUpgradeConfig() (*config.Config, error) {
	workspace := flagWorkspace
	if workspace == "" {
		workspace = cmdutil.GetWorkspace(nil)
	}
	cfg, err := config.Load(workspace)
	if err != nil {
		return nil, err
	}
	if flagServer != "" {
		cfg.ServerURL = flagServer
	}
	if flagWorkspace != "" {
		cfg.Workspace = flagWorkspace
	}
	if flagAccount != "" {
		cfg.AccountSlug = strings.TrimSpace(flagAccount)
	}
	return cfg, nil
}
