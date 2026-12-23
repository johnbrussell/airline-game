class AddLanguageToMarket < ActiveRecord::Migration[6.1]
  def up
    add_column :markets, :language, :string, null: false, default: ""
  end

  def down
    remove_column :markets, :language
  end
end
