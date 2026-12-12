class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # enum のキーを日本語の表示名にする（config/locales/ja.yml の enums.<モデル名>.<属性名>.<キー>）
  # 例: Property.human_enum_name(:category, "house") #=> "貸家"
  def self.human_enum_name(attribute, key)
    return "" if key.blank?

    I18n.t("enums.#{model_name.i18n_key}.#{attribute}.#{key}")
  end

  # レコードが持っている enum の値を日本語で返す
  # 例: property.human_enum(:category) #=> "貸家"
  def human_enum(attribute)
    self.class.human_enum_name(attribute, public_send(attribute))
  end
end
