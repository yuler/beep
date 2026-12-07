# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.2].define(version: 2026_12_07_012139) do
  create_table "account_charges", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "subscription_id"
    t.string "provider", null: false
    t.string "plan_key", null: false
    t.json "raw", null: false
    t.string "checkout_id", null: false
    t.string "currency", default: "USD"
    t.integer "amount", null: false
    t.integer "amount_refunded", default: 0
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_charges_on_account_id"
    t.index ["provider", "checkout_id"], name: "index_account_charges_on_provider_and_checkout_id"
    t.index ["subscription_id"], name: "index_account_charges_on_subscription_id"
  end

  create_table "account_invitation_acceptances", id: :uuid, force: :cascade do |t|
    t.uuid "invitation_id", null: false
    t.uuid "identity_id", null: false
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity_id"], name: "index_account_invitation_acceptances_on_identity_id"
    t.index ["invitation_id"], name: "index_account_invitation_acceptances_on_invitation_id", unique: true
    t.index ["user_id"], name: "index_account_invitation_acceptances_on_user_id"
  end

  create_table "account_invitation_declines", id: :uuid, force: :cascade do |t|
    t.uuid "invitation_id", null: false
    t.uuid "identity_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity_id"], name: "index_account_invitation_declines_on_identity_id"
    t.index ["invitation_id"], name: "index_account_invitation_declines_on_invitation_id", unique: true
  end

  create_table "account_invitations", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.uuid "invited_by_id"
    t.string "role"
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "email"], name: "index_account_invitations_on_account_id_and_email"
    t.index ["account_id"], name: "index_account_invitations_on_account_id"
    t.index ["invited_by_id"], name: "index_account_invitations_on_invited_by_id"
    t.index ["token"], name: "index_account_invitations_on_token", unique: true
  end

  create_table "account_join_codes", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "usage_count", default: 0, null: false
    t.integer "usage_limit", default: 10, null: false
    t.index ["account_id"], name: "index_account_join_codes_on_account_id", unique: true
    t.index ["code"], name: "index_account_join_codes_on_code", unique: true
  end

  create_table "account_payment_webhooks", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "provider", null: false
    t.string "event_type", null: false
    t.string "event_id", null: false
    t.json "raw", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_payment_webhooks_on_account_id"
    t.index ["provider", "event_type"], name: "index_account_payment_webhooks_on_provider_and_event_type"
  end

  create_table "account_slug_holds", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "slug", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_slug_holds_on_account_id"
    t.index ["expires_at"], name: "index_account_slug_holds_on_expires_at"
    t.index ["slug"], name: "index_account_slug_holds_on_slug"
  end

  create_table "account_subscriptions", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "provider", null: false
    t.string "plan_key", null: false
    t.json "raw", null: false
    t.string "customer_id", null: false
    t.string "subscription_id", null: false
    t.string "status", null: false
    t.integer "next_amount", null: false
    t.datetime "current_period_end"
    t.datetime "canceled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_subscriptions_on_account_id"
    t.index ["provider", "subscription_id"], name: "index_account_subscriptions_on_provider_and_subscription_id"
  end

  create_table "accounts", id: :uuid, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "description"
    t.string "name", null: false
    t.boolean "personal", default: false, null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["personal"], name: "index_accounts_on_personal"
    t.index ["slug"], name: "index_accounts_on_slug", unique: true
  end

  create_table "action_text_rich_texts", id: :uuid, force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.uuid "record_id", null: false
    t.string "record_type", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", id: :uuid, force: :cascade do |t|
    t.uuid "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.uuid "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", id: :uuid, force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", id: :uuid, force: :cascade do |t|
    t.uuid "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "beep_runs", id: :uuid, force: :cascade do |t|
    t.uuid "beep_id", null: false
    t.datetime "scheduled_for", null: false
    t.string "status", default: "pending", null: false
    t.json "result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["beep_id", "scheduled_for"], name: "index_beep_runs_on_beep_id_and_scheduled_for", unique: true
  end

  create_table "beeper_apps", id: :uuid, force: :cascade do |t|
    t.string "slug", null: false
    t.uuid "account_id"
    t.string "version", null: false
    t.json "manifest", default: {}, null: false
    t.text "source"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_beeper_apps_on_account_id"
    t.index ["slug", "account_id"], name: "index_beeper_apps_on_slug_and_account_id", unique: true
  end

  create_table "beeper_runs", id: :uuid, force: :cascade do |t|
    t.uuid "beeper_id", null: false
    t.datetime "scheduled_for", null: false
    t.string "status", default: "pending", null: false
    t.string "signal_status"
    t.json "signal_result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["beeper_id", "scheduled_for"], name: "index_beeper_runs_on_beeper_id_and_scheduled_for", unique: true
    t.index ["beeper_id"], name: "index_beeper_runs_on_beeper_id"
    t.index ["scheduled_for"], name: "index_beeper_runs_on_scheduled_for"
  end

  create_table "beepers", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "beeper_app_id", null: false
    t.string "title", null: false
    t.json "config", default: {}
    t.string "cron", null: false
    t.string "timezone", null: false
    t.string "status", default: "active", null: false
    t.datetime "next_run_at"
    t.datetime "last_run_at"
    t.string "alert_state", default: "ok", null: false
    t.integer "consecutive_failures", default: 0, null: false
    t.json "signal_metadata", default: {}, null: false
    t.json "notification_channels", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "body"
    t.index "(json_extract(signal_metadata, '$.ping_token'))", name: "index_beepers_on_ping_token", unique: true
    t.index ["account_id", "status", "next_run_at"], name: "index_beepers_on_due"
    t.index ["account_id"], name: "index_beepers_on_account_id"
    t.index ["beeper_app_id"], name: "index_beepers_on_beeper_app_id"
  end

  create_table "beeps", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "kind", null: false
    t.datetime "run_at"
    t.datetime "next_run_at"
    t.datetime "last_run_at"
    t.string "timezone", default: "UTC", null: false
    t.string "cron"
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "title", null: false
    t.text "body"
    t.json "notification_channels", default: [], null: false
    t.uuid "beeper_id"
    t.string "source_type"
    t.uuid "source_id"
    t.string "intent"
    t.json "metadata", default: {}, null: false
    t.index ["account_id"], name: "index_beeps_on_account_id"
    t.index ["beeper_id"], name: "index_beeps_on_beeper_id"
    t.index ["source_type", "source_id"], name: "index_beeps_on_source"
    t.index ["status", "next_run_at"], name: "index_beeps_on_status_and_next_run_at"
  end

  create_table "channel_authorizations", id: :uuid, force: :cascade do |t|
    t.uuid "account_id"
    t.uuid "user_id"
    t.uuid "channel_id"
    t.string "device_code", null: false
    t.string "user_code", null: false
    t.string "channel_name"
    t.string "kind", default: "cli", null: false
    t.string "status", default: "pending", null: false
    t.datetime "expires_at", null: false
    t.datetime "last_polled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_channel_authorizations_on_account_id"
    t.index ["channel_id"], name: "index_channel_authorizations_on_channel_id"
    t.index ["device_code"], name: "index_channel_authorizations_on_device_code", unique: true
    t.index ["expires_at"], name: "index_channel_authorizations_on_expires_at"
    t.index ["user_code"], name: "index_channel_authorizations_on_user_code", unique: true
    t.index ["user_id"], name: "index_channel_authorizations_on_user_id"
  end

  create_table "channel_deliveries", id: :uuid, force: :cascade do |t|
    t.uuid "channel_id", null: false
    t.uuid "beep_run_id"
    t.string "status", default: "pending", null: false
    t.json "payload", default: {}, null: false
    t.datetime "claimed_at"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["beep_run_id"], name: "index_channel_deliveries_on_beep_run_id"
    t.index ["channel_id", "status"], name: "index_channel_deliveries_on_channel_id_and_status"
    t.index ["channel_id"], name: "index_channel_deliveries_on_channel_id"
    t.index ["expires_at"], name: "index_channel_deliveries_on_expires_at"
  end

  create_table "channels", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "user_id", null: false
    t.string "kind", null: false
    t.string "name", null: false
    t.string "token", null: false
    t.string "status", default: "active", null: false
    t.json "config", default: {}, null: false
    t.datetime "last_seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status"], name: "index_channels_on_account_id_and_status"
    t.index ["account_id"], name: "index_channels_on_account_id"
    t.index ["token"], name: "index_channels_on_token", unique: true
    t.index ["user_id", "kind"], name: "index_channels_on_user_id_and_kind"
    t.index ["user_id"], name: "index_channels_on_user_id"
  end

  create_table "cli_authorizations", id: :uuid, force: :cascade do |t|
    t.uuid "identity_id"
    t.uuid "access_token_id"
    t.string "device_code", null: false
    t.string "user_code", null: false
    t.string "client_name"
    t.string "status", default: "pending", null: false
    t.datetime "expires_at", null: false
    t.datetime "last_polled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["access_token_id"], name: "index_cli_authorizations_on_access_token_id"
    t.index ["device_code"], name: "index_cli_authorizations_on_device_code", unique: true
    t.index ["expires_at"], name: "index_cli_authorizations_on_expires_at"
    t.index ["identity_id"], name: "index_cli_authorizations_on_identity_id"
    t.index ["user_code"], name: "index_cli_authorizations_on_user_code", unique: true
  end

  create_table "identities", id: :uuid, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.boolean "staff", default: false, null: false
    t.datetime "updated_at", null: false
    t.string "last_account_slug"
    t.index ["email"], name: "index_identities_on_email", unique: true
  end

  create_table "identity_access_tokens", id: :uuid, force: :cascade do |t|
    t.uuid "identity_id", null: false
    t.string "token", null: false
    t.string "description"
    t.string "permission", default: "write", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity_id"], name: "index_identity_access_tokens_on_identity_id"
    t.index ["token"], name: "index_identity_access_tokens_on_token", unique: true
  end

  create_table "invite_codes", id: :uuid, force: :cascade do |t|
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_invite_codes_on_code", unique: true
  end

  create_table "magic_links", id: :uuid, force: :cascade do |t|
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "expires_at"
    t.uuid "identity_id", null: false
    t.integer "purpose"
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_magic_links_on_code", unique: true
    t.index ["expires_at"], name: "index_magic_links_on_expires_at"
    t.index ["identity_id"], name: "index_magic_links_on_identity_id"
  end

  create_table "push_subscriptions", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "user_id", null: false
    t.text "endpoint"
    t.string "p256dh_key"
    t.string "auth_key"
    t.string "user_agent", limit: 4096
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_push_subscriptions_on_account_id"
    t.index ["user_id", "endpoint"], name: "index_push_subscriptions_on_user_id_and_endpoint", unique: true
  end

  create_table "runner_authorizations", id: :uuid, force: :cascade do |t|
    t.uuid "account_id"
    t.uuid "user_id"
    t.uuid "runner_id"
    t.string "device_code", null: false
    t.string "user_code", null: false
    t.string "runner_name"
    t.json "tags", default: [], null: false
    t.json "metadata", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.datetime "expires_at", null: false
    t.datetime "last_polled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_runner_authorizations_on_account_id"
    t.index ["device_code"], name: "index_runner_authorizations_on_device_code", unique: true
    t.index ["expires_at"], name: "index_runner_authorizations_on_expires_at"
    t.index ["runner_id"], name: "index_runner_authorizations_on_runner_id"
    t.index ["user_code"], name: "index_runner_authorizations_on_user_code", unique: true
    t.index ["user_id"], name: "index_runner_authorizations_on_user_id"
  end

  create_table "runner_jobs", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "runner_id", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.string "cron", null: false
    t.string "timezone", null: false
    t.string "status", default: "active", null: false
    t.integer "timeout_seconds", default: 60, null: false
    t.json "config", default: {}, null: false
    t.datetime "next_run_at"
    t.datetime "last_run_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status", "next_run_at"], name: "index_runner_jobs_on_due"
    t.index ["account_id"], name: "index_runner_jobs_on_account_id"
    t.index ["runner_id", "slug"], name: "index_runner_jobs_on_runner_id_and_slug", unique: true
    t.index ["runner_id"], name: "index_runner_jobs_on_runner_id"
  end

  create_table "runner_runs", id: :uuid, force: :cascade do |t|
    t.uuid "runner_job_id", null: false
    t.uuid "runner_id", null: false
    t.datetime "scheduled_for", null: false
    t.string "status", default: "pending", null: false
    t.datetime "claimed_at"
    t.string "result_status"
    t.json "result"
    t.text "log", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["runner_id", "status"], name: "index_runner_runs_on_runner_id_and_status"
    t.index ["runner_id"], name: "index_runner_runs_on_runner_id"
    t.index ["runner_job_id", "scheduled_for"], name: "index_runner_runs_on_runner_job_id_and_scheduled_for", unique: true
    t.index ["runner_job_id"], name: "index_runner_runs_on_runner_job_id"
  end

  create_table "runners", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.string "name", null: false
    t.string "token", null: false
    t.string "status", default: "offline", null: false
    t.json "tags", default: [], null: false
    t.string "version"
    t.string "os"
    t.string "arch"
    t.string "hostname"
    t.string "ip_address"
    t.datetime "last_seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status"], name: "index_runners_on_account_id_and_status"
    t.index ["account_id"], name: "index_runners_on_account_id"
    t.index ["token"], name: "index_runners_on_token", unique: true
  end

  create_table "sessions", id: :uuid, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "identity_id", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent", limit: 4096
    t.index ["identity_id"], name: "index_sessions_on_identity_id"
  end

  create_table "users", id: :uuid, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.uuid "identity_id"
    t.string "name", null: false
    t.string "role", default: "member", null: false
    t.datetime "updated_at", null: false
    t.datetime "verified_at"
    t.json "notification_channels", default: ["email"], null: false
    t.string "timezone"
    t.string "timezone_source"
    t.index ["account_id", "identity_id"], name: "index_users_on_account_id_and_identity_id", unique: true
    t.index ["account_id", "role"], name: "index_users_on_account_id_and_role"
    t.index ["identity_id"], name: "index_users_on_identity_id"
  end

  add_foreign_key "account_invitation_acceptances", "account_invitations", column: "invitation_id"
  add_foreign_key "account_invitation_acceptances", "identities"
  add_foreign_key "account_invitation_acceptances", "users"
  add_foreign_key "account_invitation_declines", "account_invitations", column: "invitation_id"
  add_foreign_key "account_invitation_declines", "identities"
  add_foreign_key "account_slug_holds", "accounts"
  add_foreign_key "beep_runs", "beeps"
  add_foreign_key "beeper_apps", "accounts"
  add_foreign_key "beeper_runs", "beepers"
  add_foreign_key "beepers", "accounts"
  add_foreign_key "beepers", "beeper_apps"
  add_foreign_key "beeps", "accounts"
  add_foreign_key "beeps", "beepers"
  add_foreign_key "channel_authorizations", "accounts"
  add_foreign_key "channel_authorizations", "channels"
  add_foreign_key "channel_authorizations", "users"
  add_foreign_key "channel_deliveries", "beep_runs"
  add_foreign_key "channel_deliveries", "channels"
  add_foreign_key "channels", "accounts"
  add_foreign_key "channels", "users"
  add_foreign_key "cli_authorizations", "identities"
  add_foreign_key "cli_authorizations", "identity_access_tokens", column: "access_token_id"
  add_foreign_key "identity_access_tokens", "identities"
  add_foreign_key "push_subscriptions", "accounts"
  add_foreign_key "push_subscriptions", "users"
  add_foreign_key "runner_authorizations", "accounts"
  add_foreign_key "runner_authorizations", "runners"
  add_foreign_key "runner_authorizations", "users"
  add_foreign_key "runner_jobs", "accounts"
  add_foreign_key "runner_jobs", "runners"
  add_foreign_key "runner_runs", "runner_jobs"
  add_foreign_key "runner_runs", "runners"
  add_foreign_key "runners", "accounts"
end
