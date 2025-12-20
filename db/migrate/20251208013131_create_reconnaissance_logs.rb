class CreateReconnaissanceLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :reconnaissance_logs do |t|
      t.string :organization_name, null: false
      t.string :domain
      t.string :location
      t.string :result_email
      t.string :method
      t.jsonb :logs, default: []
      t.timestamps

      t.index :organization_name
    end
  end
end
