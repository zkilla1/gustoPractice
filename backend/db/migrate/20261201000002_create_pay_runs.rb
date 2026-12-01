class CreatePayRuns < ActiveRecord::Migration[8.0]
  def change
    create_table :pay_runs do |t|
      t.date :period_start, null: false
      t.date :period_end, null: false
      t.date :pay_date, null: false
      t.string :status, null: false, default: "draft"
      t.integer :total_gross_cents, null: false, default: 0
      t.integer :total_net_cents, null: false, default: 0
      t.datetime :processed_at

      t.timestamps
    end

    # A pay period can only be run once.
    add_index :pay_runs, %i[period_start period_end], unique: true
  end
end
