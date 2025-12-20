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

ActiveRecord::Schema[8.0].define(version: 2025_12_08_013131) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

  create_table "reconnaissance_logs", force: :cascade do |t|
    t.string "organization_name", null: false
    t.string "domain"
    t.string "location"
    t.string "result_email"
    t.string "method"
    t.jsonb "logs", default: []
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_name"], name: "index_reconnaissance_logs_on_organization_name"
  end

  create_table "scraped_contents", force: :cascade do |t|
    t.string "url"
    t.text "content"
    t.vector "embedding"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "web_documents", force: :cascade do |t|
    t.string "url", null: false
    t.text "content"
    t.vector "embedding", limit: 768
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["embedding"], name: "index_web_documents_on_embedding", opclass: :vector_l2_ops, using: :hnsw
    t.index ["url"], name: "index_web_documents_on_url", unique: true
  end
end
