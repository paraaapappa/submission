class MegaGreeter
  attr_accessor :names

  # Create the object
  def initialize(names="World")
    @names = names
  end

  def say_hi()
    if @names == nil
      puts "Hello?"
    elsif @names.respond_to?("each")
      @names.each do |name|
        puts "Hello #{name}."
      end
    else
      puts "Hi #{@names}."
    end
  end

  def say_bye()
    if @names.nil?
      puts "Bye?"
    elsif @names.respond_to?("join")
      puts "Bye #{@names.join(", ")}."
    else
      puts "Buh bye #{names}"
    end
  end
end

# greeter = MegaGreeter.new("Tho")
# puts "================"
# greeter.say_hi()
# greeter.say_bye()

# greeter.names = "Zeke"
# puts "================"
# greeter.say_hi()
# greeter.say_bye()

# greeter.names = ["Zeke", "Tho"]
# puts "================"
# greeter.say_hi()
# greeter.say_bye()

# greeter.names = nil
# puts "================"
# greeter.say_hi()
# greeter.say_bye()
# puts "================"
