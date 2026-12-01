class CreateEmployees < ActiveRecord::Migration[8.0]
  def change
    create_table :employees do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email, null: false
      t.string :title
      t.string :pay_type, null: false # "hourly" or "salary"
      # Hourly rate for hourly employees, annual salary for salaried ones.
      t.integer :pay_rate_cents, null: false
      t.decimal :pto_balance_hours, precision: 6, scale: 2, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :employees, :email, unique: true
  end
end
