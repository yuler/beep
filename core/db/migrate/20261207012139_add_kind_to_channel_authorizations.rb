class AddKindToChannelAuthorizations < ActiveRecord::Migration[8.1]
  def change
    add_column :channel_authorizations, :kind, :string, null: false, default: "cli"
  end
end
