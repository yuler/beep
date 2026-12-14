package beep

import (
	"context"
	"encoding/json"
	"fmt"
	"strings"

	"beep/internal/client"
	"beep/internal/cmdutil"
	"beep/internal/config"
	"beep/internal/ui"
	"beep/internal/workspace"

	"github.com/spf13/cobra"
)

// NewCmdCreate creates the 'beep create' subcommand.
func NewCmdCreate() *cobra.Command {
	var (
		flagBody     string
		flagIn       string
		flagAt       string
		flagRunAt    string
		flagCron     string
		flagTimezone string
		flagChannels string
		flagChannel  string
		flagNatural  string
		flagIntent   string
		flagMetadata string
		flagDryRun   bool
	)

	cmd := &cobra.Command{
		Use:   "create <title>",
		Short: "Create a beep",
		PreRunE: func(cmd *cobra.Command, args []string) error {
			if flagMetadata != "" {
				var tmp map[string]any
				if err := json.Unmarshal([]byte(flagMetadata), &tmp); err != nil || tmp == nil {
					return fmt.Errorf("invalid --metadata: must be a valid JSON object")
				}
			}
			return nil
		},
		Long: fmt.Sprintf(`Create a beep.

Scheduling modes (mutually exclusive):
  - Instant (default): fires immediately when no schedule flags are provided
  - Relative delay:    --in (e.g. 15m, 2h, 1d)
  - Specific datetime: --at (e.g. 16:30, "2026-10-01 10:00")
  - Recurring cron:    --cron (e.g. "0 10 * * 1-5")
  - AI natural:        --natural / -n (e.g. "remind me in 30 minutes to drink water")

Note: --cron, --in, --at, and --natural are mutually exclusive.
Use --dry-run to preview the resolved beep without creating it.
Optional --body, --channels, --intent, and --metadata can also be combined with --natural.

Timezone precedence:
  If your Beep account has a configured User timezone, wall-clock times (e.g. --at 16:30)
  are scheduled in that user timezone. The --timezone flag / auto-detected machine timezone
  is sent as a fallback when no user timezone has been configured.

Examples:
  # Instant beep (fires immediately)
  %[1]s create "Deploy finished"

  # Relative delay
  %[1]s create "Meeting starts" --in 15m
  %[1]s create "Check logs" --in 2h

  # Specific datetime
  %[1]s create "Doctor appointment" --at "16:30"
  %[1]s create "Release v1.0" --at "2026-10-01 10:00"

  # Recurring cron
  %[1]s create "Daily Standup" --cron "0 10 * * 1-5"

  # Natural language via AI
  %[1]s create -n "remind me in 30 minutes to drink water"
  %[1]s create -n "remind me in 30 minutes to drink water" --dry-run`,
			config.BinaryName()),
		Args: cobra.ArbitraryArgs,
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmdutil.RunWithClient(cmd, func(ctx context.Context, cfg *config.Config, c *client.Client) error {
				tz := flagTimezone
				if tz != "" {
					if !workspace.ValidIANATimezone(tz) {
						return fmt.Errorf("invalid --timezone %q: must be a valid IANA timezone (e.g. Asia/Shanghai, UTC, America/New_York)", tz)
					}
				} else {
					if detected, ok := workspace.DetectTimezoneOK(); ok {
						tz = detected
					} else {
						tz = "UTC"
					}
				}

				channels := flagChannels
				if flagChannel != "" {
					if channels != "" && channels != flagChannel {
						return fmt.Errorf("cannot specify both --channel and --channels")
					}
					channels = flagChannel
				}

				atVal := flagAt
				if flagRunAt != "" {
					if atVal != "" && atVal != flagRunAt {
						return fmt.Errorf("cannot specify both --at and --run-at")
					}
					atVal = flagRunAt
				}

				var metadataMap map[string]any
				if flagMetadata != "" {
					_ = json.Unmarshal([]byte(flagMetadata), &metadataMap)
				}

				var params client.CreateBeepParams
				if flagNatural != "" {
					proposed, err := resolveNaturalParams(ctx, c, flagNatural, flagBody, channels, tz, flagIntent, metadataMap)
					if err != nil {
						return err
					}
					params = *proposed
				} else {
					title := strings.TrimSpace(strings.Join(args, " "))
					if title == "" {
						return fmt.Errorf("beep title is required (usage: %s create <title> [--in|--at|--cron ...] or %s create -n <prompt>)", config.BinaryName(), config.BinaryName())
					}

					schedKind := "instant"
					schedVal := ""
					if flagCron != "" {
						schedKind = "cron"
						schedVal = flagCron
					} else if flagIn != "" {
						schedKind = "delay"
						schedVal = flagIn
					} else if atVal != "" {
						schedKind = "at"
						schedVal = atVal
					}

					params = client.CreateBeepParams{
						Title:        title,
						Body:         flagBody,
						ScheduleKind: schedKind,
						ScheduleVal:  schedVal,
						Timezone:     tz,
						Channels:     channels,
						Intent:       flagIntent,
						Metadata:     metadataMap,
					}
				}

				req, err := params.ToRequest()
				if err != nil {
					return err
				}

				if flagDryRun {
					return runDryRunPreview(ctx, c, cmd, req)
				}

				var b *client.Beep
				err = ui.WithSpinner("Creating beep...", func() error {
					var createErr error
					b, createErr = c.CreateBeep(ctx, req)
					return createErr
				})
				if err != nil {
					return err
				}

				if cmdutil.IsJSON(cmd) {
					data, err := json.MarshalIndent(b, "", "  ")
					if err != nil {
						return err
					}
					fmt.Println(string(data))
					return nil
				}

				printCreatedBeep(b)
				return nil
			})
		},
		PostRun: func(cmd *cobra.Command, args []string) {
			flagBody = ""
			flagIn = ""
			flagAt = ""
			flagRunAt = ""
			flagCron = ""
			flagTimezone = ""
			flagChannels = ""
			flagChannel = ""
			flagNatural = ""
			flagIntent = ""
			flagMetadata = ""
			flagDryRun = false
		},
	}

	cmd.Flags().StringVarP(&flagBody, "body", "b", "", "Beep markdown body / message")
	cmd.Flags().StringVar(&flagIn, "in", "", "Delay duration before firing (e.g. 15m, 2h, 1d)")
	cmd.Flags().StringVar(&flagAt, "at", "", "Specific time to fire (e.g. 16:30, 2026-10-01 10:00)")
	cmd.Flags().StringVar(&flagRunAt, "run-at", "", "Alias for --at: specific time to fire")
	cmd.Flags().StringVarP(&flagCron, "cron", "c", "", "Recurring cron schedule (e.g. '0 9 * * *')")
	cmd.Flags().StringVarP(&flagTimezone, "timezone", "z", "", "Timezone fallback if not configured on user account (defaults to local timezone)")
	cmd.Flags().StringVar(&flagChannels, "channels", "", "Comma-separated channel kinds (email, web_push, cli, ios) or channel IDs")
	cmd.Flags().StringVar(&flagChannel, "channel", "", "Alias for --channels: channel kind (email, web_push, cli, ios) or channel ID")
	cmd.Flags().StringVarP(&flagNatural, "natural", "n", "", "Natural language beep prompt parsed by AI")
	cmd.Flags().StringVar(&flagIntent, "intent", "", "Optional intent identifier (e.g. lunch_break)")
	cmd.Flags().StringVarP(&flagMetadata, "metadata", "m", "", "Optional metadata JSON object")
	cmd.Flags().BoolVar(&flagDryRun, "dry-run", false, "Preview the resolved beep without creating it")
	cmd.MarkFlagsMutuallyExclusive("cron", "in", "at", "natural")
	cmd.MarkFlagsMutuallyExclusive("cron", "in", "run-at", "natural")
	cmd.MarkFlagsMutuallyExclusive("at", "run-at")
	cmd.MarkFlagsMutuallyExclusive("channels", "channel")

	return cmd
}

func resolveNaturalParams(ctx context.Context, c *client.Client, prompt, bodyFlag, channelsFlag, tz, intentFlag string, metadata map[string]any) (*client.CreateBeepParams, error) {
	var proposal *client.BeepProposal
	err := ui.WithSpinner("Analyzing natural language prompt with AI...", func() error {
		var pErr error
		proposal, pErr = c.ProposeBeep(ctx, prompt, tz)
		return pErr
	})
	if err != nil {
		return nil, fmt.Errorf("natural language parse failed: %w", err)
	}

	if proposal.HasErrors() {
		return nil, fmt.Errorf("could not understand beep: %s", strings.Join(proposal.Errors, ", "))
	}
	if proposal.Title == "" {
		if proposal.Message != "" {
			return nil, fmt.Errorf("could not understand beep: %s", proposal.Message)
		}
		return nil, fmt.Errorf("could not understand beep from prompt")
	}

	body := proposal.Body
	if bodyFlag != "" {
		body = bodyFlag
	}

	resolvedTz := proposal.Timezone
	if resolvedTz == "" || !workspace.ValidIANATimezone(resolvedTz) {
		resolvedTz = tz
	}
	if resolvedTz == "" || !workspace.ValidIANATimezone(resolvedTz) {
		resolvedTz = "UTC"
	}

	schedKind := "instant"
	schedVal := ""
	if proposal.Kind == "recurring" && proposal.Cron != "" {
		schedKind = "cron"
		schedVal = proposal.Cron
	} else if proposal.RunAt != "" {
		schedKind = "at"
		schedVal = proposal.RunAt
	}

	channels := channelsFlag
	if channels == "" && len(proposal.Channels) > 0 {
		channels = strings.Join(proposal.Channels, ",")
	}

	intent := intentFlag
	if intent == "" && proposal.Intent != "" {
		intent = proposal.Intent
	}

	metadataVal := metadata
	if metadataVal == nil && proposal.Metadata != nil {
		metadataVal = proposal.Metadata
	}

	return &client.CreateBeepParams{
		Title:        proposal.Title,
		Body:         body,
		ScheduleKind: schedKind,
		ScheduleVal:  schedVal,
		Timezone:     resolvedTz,
		Channels:     channels,
		Intent:       intent,
		Metadata:     metadataVal,
	}, nil
}

func runDryRunPreview(ctx context.Context, c *client.Client, cmd *cobra.Command, req *client.CreateBeepRequest) error {
	var preview *client.BeepPreview
	err := ui.WithSpinner("Validating beep preview...", func() error {
		var pErr error
		preview, pErr = c.PreviewBeep(ctx, req)
		return pErr
	})
	if err != nil {
		return err
	}
	if len(preview.Errors) > 0 {
		return fmt.Errorf("invalid beep: %s", strings.Join(preview.Errors, ", "))
	}

	if cmdutil.IsJSON(cmd) {
		data, err := json.MarshalIndent(preview, "", "  ")
		if err != nil {
			return err
		}
		fmt.Println(string(data))
		return nil
	}

	ui.PrintBeepPreview(preview, "Beep Preview (dry-run):")
	return nil
}

func printCreatedBeep(b *client.Beep) {
	fmt.Println(ui.Success("Created beep %s (%s)", ui.Bold(b.Title), ui.Dim(b.ID)))
	if b.Intent != "" {
		fmt.Printf("  %s %s\n", ui.Dim("Intent:"), b.Intent)
	}
	if len(b.Metadata) > 0 {
		if metaBytes, err := json.Marshal(b.Metadata); err == nil {
			fmt.Printf("  %s %s\n", ui.Dim("Metadata:"), string(metaBytes))
		}
	}
	fmt.Printf("  %s %s\n", ui.Dim("Schedule:"), FormatBeepSchedule(b))
	if b.Timezone != "" {
		fmt.Printf("  %s %s\n", ui.Dim("Timezone:"), b.Timezone)
	}
	if len(b.NotificationChannels) > 0 {
		fmt.Printf("  %s %s\n", ui.Dim("Channels:"), strings.Join(b.NotificationChannels, ", "))
	}
}
