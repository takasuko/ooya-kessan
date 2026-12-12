class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  # ログイン中のユーザーの物件（MVP では 1 ユーザー 1 物件）。
  # 必ず Current.user から辿るので、他のユーザーの物件は取れない
  def current_property
    @current_property ||= Current.user&.properties&.order(:id)&.first
  end
end
