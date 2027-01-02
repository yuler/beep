package beep

import (
	"context"
	"fmt"
	"strings"

	"beep/internal/client"
	"beep/internal/config"
	"beep/internal/ui"

	"github.com/spf13/cobra"
)

// NewCmdBeep creates and returns the parent 'beep' command.
func NewCmdBeep() *cobra.Command {
	cmd := &cobra.Command{
		Use:   "beep",
		Short: fmt.Sprintf("Alias for top-level beep commands (%[1]s beep create = %[1]s create)", config.BinaryName()),
		Long: ui.Bold(ui.Cyan("Beep Management")) + fmt.Sprintf(` - Create, list, trigger, pause, and delete beeps.

These commands are also available at the top level, so the extra "beep" can be omitted:
  %[1]s beep create  ==  %[1]s create
  %[1]s beep list    ==  %[1]s list`, config.BinaryName()),
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmd.Help()
		},
	}

	cmd.AddCommand(NewCmdList())
	cmd.AddCommand(NewCmdShow())
	cmd.AddCommand(NewCmdCreate())
	cmd.AddCommand(NewCmdDelete())
	cmd.AddCommand(NewCmdPause())
	cmd.AddCommand(NewCmdResume())
	cmd.AddCommand(NewCmdRun())

	return cmd
}

// ResolveBeepID resolves a required beep ID from positional arguments.
func ResolveBeepID(_ context.Context, _ *client.Client, _ *cobra.Command, args []string, action string) (string, error) {
	if len(args) > 0 && strings.TrimSpace(args[0]) != "" {
		return strings.TrimSpace(args[0]), nil
	}
	return "", fmt.Errorf("beep ID is required (usage: %s %s <id>)", config.BinaryName(), action)
}

func FormatBeepStatus(s string) string {
	switch strings.ToLower(s) {
	case "active":
		return ui.Green("active")
	case "firing":
		return ui.Yellow("firing")
	case "paused":
		return ui.Dim("paused")
	case "completed":
		return ui.Dim("completed")
	case "cancelled":
		return ui.Dim("cancelled")
	default:
		return s
	}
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

func FormatBeepSchedule(b *client.Beep) string {
	if b.Kind == "recurring" && b.Cron != "" {
		return "cron: " + b.Cron
	}
	if b.NextRunAt != "" {
		return ui.FormatTimestamp(b.NextRunAt, b.Timezone)
	}
	if b.RunAt != "" {
		return ui.FormatTimestamp(b.RunAt, b.Timezone)
	}
	return ui.Dim("instant")
}
