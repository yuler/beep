package beeper

import (
	"context"
	"encoding/json"
	"fmt"
	"net/url"
	"strings"

	"beep/internal/client"
	"beep/internal/cmdutil"
	"beep/internal/config"
	"beep/internal/ui"
	"beep/internal/workspace"

	"github.com/spf13/cobra"
)

// NewCmdCreate creates the 'beeper create' subcommand.
func NewCmdCreate() *cobra.Command {
	var (
		flagApp      string
		flagTitle    string
		flagBody     string
		flagCron     string
		flagTimezone string
		flagChannels string
		flagConfigs  []string
	)

	cmd := &cobra.Command{
		Use:   "create",
		Short: "Create a monitor probe beeper",
		Long: fmt.Sprintf(`Create a monitor probe beeper.

Specify --app (required) along with any probe options via flags.
Run '%[1]s beeper apps' to view available app templates.

Examples:
  # Heartbeat probe
  %[1]s beeper create --app heartbeat --title "Production API Heartbeat" --cron "*/5 * * * *"

  # HTTP check probe
  %[1]s beeper create --app http --title "Website Health" --cron "*/5 * * * *" --config url=https://example.com`,
			config.BinaryName()),
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmdutil.RunWithClient(cmd, func(ctx context.Context, cfg *config.Config, c *client.Client) error {
				appSlug := strings.TrimSpace(flagApp)
				if appSlug == "" {
					return fmt.Errorf("--app slug is required (view available apps with '%s beeper apps')", config.BinaryName())
				}

				title := strings.TrimSpace(flagTitle)
				cron := strings.TrimSpace(flagCron)
				configMap := make(map[string]any)

				for _, item := range flagConfigs {
					parts := strings.SplitN(item, "=", 2)
					if len(parts) != 2 || strings.TrimSpace(parts[0]) == "" {
						return fmt.Errorf("invalid --config %q: must be in key=value format", item)
					}
					configMap[strings.TrimSpace(parts[0])] = strings.TrimSpace(parts[1])
				}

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

				params := client.CreateBeeperParams{
					AppSlug:  appSlug,
					Title:    title,
					Body:     strings.TrimSpace(flagBody),
					Cron:     cron,
					Timezone: tz,
					Config:   configMap,
					Channels: flagChannels,
				}

				if params.Title == "" {
					selectedApp, err := c.GetBeeperApp(ctx, params.AppSlug)
					if err != nil {
						return fmt.Errorf("failed to fetch beeper app %s: %w", params.AppSlug, err)
					}
					params.Title = selectedApp.Name
					if params.Cron == "" {
						params.Cron = selectedApp.DefaultCron
					}
				}

				req, err := params.ToRequest()
				if err != nil {
					return err
				}

				var b *client.Beeper
				err = ui.WithSpinner("Creating beeper...", func() error {
					var createErr error
					b, createErr = c.CreateBeeper(ctx, req)
					return createErr
				})
				if err != nil {
					return err
				}

				if cmdutil.IsJSON(cmd) {
					redacted := b.Redacted(true)
					data, err := json.MarshalIndent(redacted, "", "  ")
					if err != nil {
						return err
					}
					fmt.Println(string(data))
					return nil
				}

				fmt.Println(ui.Success("Created beeper %s (%s)", ui.Bold(b.Title), ui.Dim(b.ID)))
				fmt.Printf("  %s %s\n", ui.Dim("App:"), params.AppSlug)
				if b.Cron != "" {
					fmt.Printf("  %s %s\n", ui.Dim("Cron:"), b.Cron)
				}
				if b.PingToken != "" {
					fmt.Printf("  %s %s\n", ui.Dim("Ping Token:"), ui.Yellow(b.PingToken))
					fmt.Printf("  %s %s/api/v1/beeper_apps/heartbeat/pings/%s\n",
						ui.Dim("Ping URL:"),
						cfg.ServerURL,
						url.PathEscape(b.PingToken),
					)
				}
				return nil
			})
		},
	}

	cmd.Flags().StringVar(&flagApp, "app", "", "Beeper app slug (e.g. 'heartbeat-ping')")
	cmd.Flags().StringVar(&flagTitle, "title", "", "Beeper probe title")
	cmd.Flags().StringVarP(&flagBody, "body", "b", "", "Description / body for this monitor")
	cmd.Flags().StringVarP(&flagCron, "cron", "c", "", "Recurring cron schedule (e.g. '*/5 * * * *')")
	cmd.Flags().StringVarP(&flagTimezone, "timezone", "z", "", "Timezone (defaults to local timezone)")
	cmd.Flags().StringVar(&flagChannels, "channels", "", "Comma-separated channel kinds (email, web_push, cli, ios) or channel IDs")
	cmd.Flags().StringSliceVar(&flagConfigs, "config", nil, "App config key=value pair (can be specified multiple times)")

	return cmd
}
