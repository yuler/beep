package beeper

import (
	"context"
	"fmt"
	"strings"

	"beep/internal/client"
	"beep/internal/config"
	"beep/internal/ui"

	"github.com/spf13/cobra"
)

// NewCmdBeeper creates and returns the parent 'beeper' command.
func NewCmdBeeper() *cobra.Command {
	cmd := &cobra.Command{
		Use:   "beeper",
		Short: "Manage monitor probe beepers",
		Long:  ui.Bold(ui.Cyan("Beeper Management")) + ` - Manage monitoring probes, view catalog apps, and check probe runs.`,
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmd.Help()
		},
	}

	cmd.AddCommand(NewCmdList())
	cmd.AddCommand(NewCmdShow())
	cmd.AddCommand(NewCmdApps())
	cmd.AddCommand(NewCmdCreate())
	cmd.AddCommand(NewCmdDelete())
	cmd.AddCommand(NewCmdPause())
	cmd.AddCommand(NewCmdResume())
	cmd.AddCommand(NewCmdRun())
	cmd.AddCommand(NewCmdRuns())

	return cmd
}

// ResolveBeeperID resolves a required beeper ID from positional arguments.
func ResolveBeeperID(_ context.Context, _ *client.Client, _ *cobra.Command, args []string, action string) (string, error) {
	if len(args) > 0 && strings.TrimSpace(args[0]) != "" {
		return strings.TrimSpace(args[0]), nil
	}
	return "", fmt.Errorf("beeper ID is required (usage: %s beeper %s <id>)", config.BinaryName(), action)
}

func FormatBeeperStatus(s string) string {
	switch strings.ToLower(s) {
	case "active":
		return ui.Green("active")
	case "paused":
		return ui.Yellow("paused")
	case "disabled":
		return ui.Dim("disabled")
	default:
		return s
	}
}

func FormatBeeperAlert(s string) string {
	switch strings.ToLower(s) {
	case "ok", "clear", "healthy":
		return ui.Green(s)
	case "firing", "alerting", "critical":
		return ui.Red(s)
	case "pending":
		return ui.Yellow(s)
	default:
		return ui.Dim(s)
	}
}

func FormatBeeperSchedule(cron string) string {
	if cron == "" {
		return ui.Dim("webhook only")
	}
	return cron
}

func FormatRunStatus(s string) string {
	switch strings.ToLower(s) {
	case "succeeded", "ok":
		return ui.Green(s)
	case "failed", "error":
		return ui.Red(s)
	case "firing", "running":
		return ui.Yellow(s)
	default:
		return s
	}
}
