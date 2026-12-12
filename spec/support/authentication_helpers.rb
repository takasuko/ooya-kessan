module AuthenticationHelpers
  # ログイン画面と同じ送信をして、ログイン状態にする
  def sign_in_as(user, password: "password123")
    post session_path, params: { email_address: user.email_address, password: password }
  end
end
