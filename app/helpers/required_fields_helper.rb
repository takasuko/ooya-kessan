# 必須の欄の印「※」。どの画面でも同じ見た目・同じ読み上げになるように、ここにまとめる。
# 印を付ける欄は、入力欄の required 属性とモデルのバリデーションにそろえる
module RequiredFieldsHelper
  # 赤い「※」。画面には※だけを表示し、スクリーンリーダーは※の代わりに「必須」と読む
  def required_mark
    safe_join([
      tag.span("※", class: "ml-0.5 font-bold text-red-600", aria: { hidden: true }),
      tag.span("必須", class: "sr-only")
    ])
  end

  # 必須の欄のラベル。text を省くと、form.label と同じく ja.yml の項目名になる
  # 例: required_label(form, :name) / required_label(form, :email_address, "メールアドレス")
  def required_label(form, attribute, text = nil)
    form.label(attribute, class: "block text-xs text-gray-600") do |label|
      safe_join([ text || label.translation, required_mark ])
    end
  end

  # フォームの上に出す「※は必須項目です」
  def required_note
    tag.p(class: "mb-3 text-xs text-gray-600") do
      safe_join([ tag.span("※", class: "font-bold text-red-600"), "は必須項目です" ])
    end
  end
end
