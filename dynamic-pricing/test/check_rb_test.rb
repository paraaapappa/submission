require 'minitest/autorun'
require_relative './check_rb'

class XDKappaChungusTest < ActiveSupport::TestCase
  # def setup
  #   @greeter = MegaGreeter.new
  # end

  def test_def_init
    greeter = MegaGreeter.new
    assert_equal "World", greeter.names
  end
end

class PepeHands < ActiveSupport::TestCase
  # def setup
  #   @greeter = MegaGreeter.new
  # end

  def test_def_init
    greeter = MegaGreeter.new
    assert_equal "World", greeter.names
  end
end
