class CreatePaystubs < ActiveRecord::Migration[8.0]
  def change
    create_table :paystubs do |t|
      t.references :pay_run, null: false, foreign_key: true
      t.references :employee, null: false, foreign_key: true
      t.decimal :regular_hours, precision: 6, scale: 2, null: false, default: 0
      t.decimal :overtime_hours, precision: 6, scale: 2, null: false, default: 0
      t.integer :gross_cents, null: false
      t.integer :federal_withholding_cents, null: false
      t.integer :social_security_cents, null: false
      t.integer :medicare_cents, null: false
      t.integer :net_cents, null: false

      t.timestamps
    end

    # One paystub per employee per pay run.
    add_index :paystubs, %i[pay_run_id employee_id], unique: true
  end
end
