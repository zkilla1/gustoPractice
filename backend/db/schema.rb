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

ActiveRecord::Schema[8.0].define(version: 2026_12_01_000004) do
  create_table "employees", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "email", null: false
    t.string "title"
    t.string "pay_type", null: false
    t.integer "pay_rate_cents", null: false
    t.decimal "pto_balance_hours", precision: 6, scale: 2, default: "0.0", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_employees_on_email", unique: true
  end

  create_table "pay_runs", force: :cascade do |t|
    t.date "period_start", null: false
    t.date "period_end", null: false
    t.date "pay_date", null: false
    t.string "status", default: "draft", null: false
    t.integer "total_gross_cents", default: 0, null: false
    t.integer "total_net_cents", default: 0, null: false
    t.datetime "processed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["period_start", "period_end"], name: "index_pay_runs_on_period_start_and_period_end", unique: true
  end

  create_table "paystubs", force: :cascade do |t|
    t.integer "pay_run_id", null: false
    t.integer "employee_id", null: false
    t.decimal "regular_hours", precision: 6, scale: 2, default: "0.0", null: false
    t.decimal "overtime_hours", precision: 6, scale: 2, default: "0.0", null: false
    t.integer "gross_cents", null: false
    t.integer "federal_withholding_cents", null: false
    t.integer "social_security_cents", null: false
    t.integer "medicare_cents", null: false
    t.integer "net_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_paystubs_on_employee_id"
    t.index ["pay_run_id", "employee_id"], name: "index_paystubs_on_pay_run_id_and_employee_id", unique: true
    t.index ["pay_run_id"], name: "index_paystubs_on_pay_run_id"
  end

  create_table "time_off_requests", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.decimal "hours", precision: 6, scale: 2, null: false
    t.string "status", default: "pending", null: false
    t.string "reason"
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_time_off_requests_on_employee_id"
    t.index ["status"], name: "index_time_off_requests_on_status"
  end

  add_foreign_key "paystubs", "employees"
  add_foreign_key "paystubs", "pay_runs"
  add_foreign_key "time_off_requests", "employees"
end
