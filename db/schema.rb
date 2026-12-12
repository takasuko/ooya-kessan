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

ActiveRecord::Schema[8.1].define(version: 2026_12_12_153922) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "contracts", force: :cascade do |t|
    t.bigint "room_id", null: false
    t.string "tenant_name", null: false
    t.string "tenant_address"
    t.date "starts_on"
    t.date "ends_on"
    t.date "moved_in_on", null: false
    t.date "moved_out_on"
    t.integer "monthly_rent", default: 0, null: false
    t.integer "common_fee", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["room_id"], name: "index_contracts_on_room_id"
  end

  create_table "deposit_movements", force: :cascade do |t|
    t.bigint "contract_id", null: false
    t.bigint "monthly_entry_id"
    t.integer "kind", null: false
    t.integer "amount", null: false
    t.date "occurred_on", null: false
    t.string "memo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contract_id", "occurred_on"], name: "index_deposit_movements_on_contract_id_and_occurred_on"
    t.index ["monthly_entry_id"], name: "index_deposit_movements_on_monthly_entry_id", unique: true
  end

  create_table "monthly_entries", force: :cascade do |t|
    t.bigint "contract_id", null: false
    t.date "target_month", null: false
    t.date "posting_month", null: false
    t.integer "rent", default: 0, null: false
    t.integer "common_fee", default: 0, null: false
    t.integer "parking_fee", default: 0, null: false
    t.integer "key_money", default: 0, null: false
    t.integer "other_income", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contract_id", "target_month"], name: "index_monthly_entries_on_contract_id_and_target_month", unique: true
  end

  create_table "properties", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.integer "category", null: false
    t.string "address", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_properties_on_user_id"
  end

  create_table "rooms", force: :cascade do |t|
    t.bigint "property_id", null: false
    t.string "number", null: false
    t.decimal "area", precision: 8, scale: 2
    t.integer "usage", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["property_id", "number"], name: "index_rooms_on_property_id_and_number", unique: true
    t.index ["property_id"], name: "index_rooms_on_property_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "contracts", "rooms"
  add_foreign_key "deposit_movements", "contracts"
  add_foreign_key "deposit_movements", "monthly_entries"
  add_foreign_key "monthly_entries", "contracts"
  add_foreign_key "properties", "users"
  add_foreign_key "rooms", "properties"
  add_foreign_key "sessions", "users"
end
