module DeviseTokenAuth
  module Identities
    # Domain (tenant) of the current request; nil outside requests.
    class Current < ActiveSupport::CurrentAttributes
      attribute :domain_id
    end
  end
end
