class CreateWebDocuments < ActiveRecord::Migration[8.0]
  def change
    create_table :web_documents do |t|
      t.string :url, null: false
      t.text :content
      # 768 dimensions (Standard for Llama 3 / Nomic Embeddings)
      t.vector :embedding, limit: 768
      t.timestamps
    end

    add_index :web_documents, :url, unique: true
    # HNSW Index for fast similarity search
    add_index :web_documents, :embedding, using: :hnsw, opclass: :vector_l2_ops
  end
end
