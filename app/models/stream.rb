class Stream < ApplicationRecord
  def to_param
    name
  end
end
