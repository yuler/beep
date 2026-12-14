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
	flagUpgradeYes     bool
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

	cmd.Flags().BoolVarP(&flagUpgradeCheck, "check", "c", false, "Check for available updates without installing")
	cmd.Flags().StringVar(&flagUpgradeVersion, "version", "", "Target release version or tag to install (e.g. v0.2.2)")
	cmd.Flags().BoolVarP(&flagUpgradeForce, "force", "f", false, "Force reinstall even if already on the target version")
	cmd.Flags().BoolVarP(&flagUpgradeYes, "yes", "y", false, "Automatically confirm upgrade without interactive prompt")
	cmd.Flags().BoolVar(&flagUpgradeRestart, "restart", false, "Automatically restart running background daemons after upgrade")

	return cmd
}

var upgradeCmd = newUpgradeCmd()

func runUpgrade(cmd *cobra.Command, args []string) error {
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	repo := updater.GetRepo()
	targetVer := strings.TrimSpace(flagUpgradeVersion)

	// --check mode
	if flagUpgradeCheck {
		fmt.Printf("%s Checking for updates (%s)...\n", ui.Cyan("●"), repo)
		var rel *updater.ReleaseInfo
		var err error
		if targetVer == "" || strings.EqualFold(targetVer, "latest") {
			rel, err = updater.FetchLatestRelease(ctx, repo)
		} else {
			rel, err = updater.FetchReleaseByTag(ctx, repo, targetVer)
		}
		if err != nil {
			return fmt.Errorf("failed to check release: %w", err)
		}

		cmp := updater.CompareVersions(rel.Tag, version.Version)
		if cmp > 0 {
			fmt.Println()
			fmt.Printf("%s %s\n", ui.Yellow("!"), ui.Bold(fmt.Sprintf("A new release of %s is available: %s → %s", config.BinaryName(), ui.Dim(version.Version), ui.Green(rel.Tag))))
			if rel.HTMLURL != "" {
				fmt.Printf("  %s %s\n", ui.Dim("Release notes:"), ui.Cyan(rel.HTMLURL))
			}
			fmt.Printf("  %s Run %s to update.\n", ui.Dim("Action:       "), ui.Bold(ui.Cyan(fmt.Sprintf("%s upgrade", config.BinaryName()))))
		} else if cmp == 0 {
			fmt.Printf("%s %s is already up to date (%s)\n", ui.Green("✓"), config.BinaryName(), ui.Bold(version.Version))
		} else {
			fmt.Printf("%s Current version (%s) is newer than release (%s)\n", ui.Cyan("ℹ"), version.Version, rel.Tag)
		}
		return nil
	}

	// Upgrade mode: first query release info
	fmt.Printf("%s Resolving release version (%s)...\n", ui.Cyan("●"), repo)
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

	cmp := updater.CompareVersions(rel.Tag, version.Version)
	if cmp == 0 && !flagUpgradeForce {
		fmt.Printf("%s %s is already at the target version %s (%s)\n", ui.Green("✓"), config.BinaryName(), ui.Bold(rel.Tag), ui.Dim("use --force to reinstall"))
		return nil
	}

	// Interactive confirmation if running in a TTY and not auto-approved
	if !flagUpgradeYes && cmdutil.IsInteractive(cmd) {
		actionDesc := fmt.Sprintf("Upgrade %s from %s to %s?", config.BinaryName(), version.Version, rel.Tag)
		if cmp < 0 {
			actionDesc = fmt.Sprintf("Downgrade %s from %s to %s?", config.BinaryName(), version.Version, rel.Tag)
		} else if cmp == 0 {
			actionDesc = fmt.Sprintf("Reinstall %s version %s?", config.BinaryName(), rel.Tag)
		}

		if rel.HTMLURL != "" {
			fmt.Printf("  %s %s\n", ui.Dim("Release:"), ui.Cyan(rel.HTMLURL))
		}
		confirm, err := ui.PromptConfirm(actionDesc, false)
		if err != nil {
			return err
		}
		if !confirm {
			fmt.Println(ui.Dim("Upgrade canceled."))
			return nil
		}
	}

	// Load config to check daemon and workspace
	cfg, _ := loadUpgradeConfig()
	ws := ""
	if cfg != nil {
		ws = cfg.Workspace
	}

	// Execute upgrade
	res, err := updater.Upgrade(ctx, updater.UpgradeOptions{
		TargetVersion: rel.Tag,
		Force:         flagUpgradeForce,
		Repo:          repo,
		Workspace:     ws,
		Release:       rel,
		OnProgress: func(stage string) {
			fmt.Printf("%s %s\n", ui.Cyan("●"), stage)
		},
	})
	if err != nil {
		return err
	}

	fmt.Println()
	fmt.Printf("%s %s (%s)\n",
		ui.Green("✓"),
		ui.Bold(fmt.Sprintf("Successfully upgraded %s to %s", config.BinaryName(), res.NewVersion)),
		ui.Dim(res.ExecutablePath),
	)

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
	if !shouldRestart && !flagUpgradeYes && cmdutil.IsInteractive(cmd) {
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
