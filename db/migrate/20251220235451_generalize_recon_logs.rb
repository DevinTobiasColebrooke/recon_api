class GeneralizeReconLogs < ActiveRecord::Migration[8.0]
  def change
    rename_column :reconnaissance_logs, :organization_name, :query
    change_column_null :reconnaissance_logs, :query, true
    rename_column :reconnaissance_logs, :result_email, :report
    change_column :reconnaissance_logs, :report, :text
  end
end
