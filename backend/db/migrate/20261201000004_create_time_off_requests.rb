class CreateTimeOffRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :time_off_requests do |t|
      t.references :employee, null: false, foreign_key: true
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.decimal :hours, precision: 6, scale: 2, null: false
      t.string :status, null: false, default: "pending"
      t.string :reason
      t.datetime :reviewed_at

      t.timestamps
    end

    add_index :time_off_requests, :status
  end
end
