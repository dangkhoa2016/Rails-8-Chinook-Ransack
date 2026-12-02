
module StringExtensions
  def to_yes_no
    case downcase
    when 'true', 'yes', '1'
      true
    when 'false', 'no', '0'
      false
    else
      nil
    end
  end
end

String.include StringExtensions
