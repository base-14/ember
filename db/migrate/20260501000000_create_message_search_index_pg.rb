class CreateMessageSearchIndexPg < ActiveRecord::Migration[8.2]
  def up
    create_table :message_search_index, id: false do |t|
      t.bigint   :rowid,    null: false, primary_key: true
      t.text     :body
      t.tsvector :body_tsv
    end

    add_index :message_search_index, :body_tsv,
              using: :gin,
              name:  "index_message_search_index_on_body_tsv"

    execute <<~SQL
      CREATE OR REPLACE FUNCTION message_search_index_tsv_trigger() RETURNS trigger AS $$
      BEGIN
        NEW.body_tsv := to_tsvector('english', COALESCE(NEW.body, ''));
        RETURN NEW;
      END
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER message_search_index_tsv_update
        BEFORE INSERT OR UPDATE OF body ON message_search_index
        FOR EACH ROW EXECUTE FUNCTION message_search_index_tsv_trigger();
    SQL
  end

  def down
    execute "DROP TRIGGER IF EXISTS message_search_index_tsv_update ON message_search_index"
    execute "DROP FUNCTION IF EXISTS message_search_index_tsv_trigger()"
    drop_table :message_search_index
  end
end
