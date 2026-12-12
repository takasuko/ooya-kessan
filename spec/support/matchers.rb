# 「変わらない」を and でつなげるためのマッチャー
# 例: expect { ... }.to not_change(MonthlyEntry, :count).and not_change(DepositMovement, :count)
RSpec::Matchers.define_negated_matcher :not_change, :change
