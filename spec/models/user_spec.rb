require "rails_helper"

RSpec.describe User, type: :model do
  describe "バリデーション" do
    it "メールアドレスとパスワードがあれば有効" do
      expect(build(:user)).to be_valid
    end

    describe "email_address" do
      it "空だと無効" do
        user = build(:user, email_address: "")
        expect(user).to be_invalid
        expect(user.errors[:email_address]).to include("を入力してください")
      end

      it "同じメールアドレスは登録できない" do
        create(:user, email_address: "taken@example.com")
        user = build(:user, email_address: "taken@example.com")
        expect(user).to be_invalid
        expect(user.errors[:email_address]).to include("はすでに存在します")
      end

      it "大文字と小文字の違いだけのメールアドレスも重複として扱う" do
        create(:user, email_address: "taken@example.com")
        expect(build(:user, email_address: "TAKEN@example.com")).to be_invalid
      end

      it "形式が正しくないと無効" do
        user = build(:user, email_address: "not-an-email")
        expect(user).to be_invalid
        expect(user.errors[:email_address]).to include("は不正な値です")
      end

      it "前後の空白を除き、小文字にそろえて保存する" do
        user = create(:user, email_address: "  User@Example.COM ")
        expect(user.email_address).to eq "user@example.com"
      end
    end

    describe "password" do
      it "空だと無効" do
        user = build(:user, password: "", password_confirmation: "")
        expect(user).to be_invalid
        expect(user.errors[:password]).to include("を入力してください")
      end

      it "7文字だと無効" do
        user = build(:user, password: "a" * 7, password_confirmation: "a" * 7)
        expect(user).to be_invalid
        expect(user.errors[:password]).to include("は8文字以上で入力してください")
      end

      it "8文字なら有効" do
        expect(build(:user, password: "a" * 8, password_confirmation: "a" * 8)).to be_valid
      end

      it "確認用と一致しないと無効" do
        user = build(:user, password: "password123", password_confirmation: "different123")
        expect(user).to be_invalid
        expect(user.errors[:password_confirmation]).to be_present
      end

      it "確認用が空・送られてこないと無効" do
        [ "", nil ].each do |confirmation|
          user = build(:user, password: "password123", password_confirmation: confirmation)
          expect(user).to be_invalid
          expect(user.errors[:password_confirmation]).to include("を入力してください")
        end
      end

      it "パスワードを変えない更新では、確認用はいらない" do
        user = User.find(create(:user).id)
        expect(user.update(email_address: "changed@example.com")).to be true
      end
    end
  end
end
