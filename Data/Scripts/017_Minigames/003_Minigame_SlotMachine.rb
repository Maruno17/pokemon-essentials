#===============================================================================
# "Slot Machine" mini-game.
# By Maruno.
#-------------------------------------------------------------------------------
# Run with:      pbSlotMachine(odds_set = 0, theme = nil)
# e.g.
#                pbSlotMachine
#                pbSlotMachine(1)
#                pbSlotMachine(0, "blue")
#
# odds_set determines which set of numbers in UI::SlotMachine::WIN_RATES to use
# to calculate win chances. By default, 1 is better than 0.
# theme is a string tacked on to the end of a Slot Machine graphic's filename
# after an underscore.
#===============================================================================
Settings::AUDIO_ME_FILES[:slot_machine_win]     = "Slots win"
Settings::AUDIO_ME_FILES[:slot_machine_big_win] = "Slots big win"
Settings::AUDIO_ME_FILES[:slot_machine_lose]    = ""
Settings::AUDIO_SE_FILES[:slot_machine_insert_coin]      = "Slots coin"
Settings::AUDIO_SE_FILES[:slot_machine_stop_reel]        = "Slots stop"
Settings::AUDIO_SE_FILES[:slot_machine_payout_coin]      = "Slots payout"
Settings::AUDIO_SE_FILES[:slot_machine_payout_last_coin] = "Slots payout last"

#===============================================================================
# NOTE: @index is that of the top icon drawn in this bitmap, which is off-screen
#       (except while spinning). The icon below it on the reel is @index - 1,
#       etc.
#===============================================================================
class UI::SlotMachineReel < BitmapSprite
  attr_reader :reel
  attr_reader :index

  REEL_SIZE = [64, 144]
  ICON_SIZE = [64, 48]
  ICON_SETS = [   # Reel 1, reel 2, reel 3
    [:high1, :low2, :replay, :blue7, :high1,
     :low1, :red7, :low2, :high1, :cherries,
     :blue7, :high2, :replay, :low2, :red7,
     :low1, :high1, :low2, :replay, :high1,
     :blue7, :cherries, :high2, :red7],
    [:cherries, :high2, :replay, :low1, :low2,
     :high2, :blue7, :cherries, :low1, :red7,
     :high2, :cherries, :low1, :high1, :replay,
     :high2, :cherries, :low1, :blue7, :high2,
     :cherries, :low1, :red7],
    [:blue7, :low2, :low1, :high2, :high1,
     :low2, :low1, :high2, :high1, :low2,
     :low1, :replay, :high2, :high1, :low2,
     :low1, :high2, :high1, :low2, :low1,
     :high2, :red7]
  ]
  # Where each icon is in the graphic.
  ICON_POSITION = {
    :cherries => 0,
    :low1     => 1,
    :low2     => 2,
    :high1    => 3,
    :high2    => 4,
    :red7     => 5,
    :blue7    => 6,
    :replay   => 7
  }
  SPIN_SPEED = 800   # Pixels moved per second

  def initialize(x, y, reel_num, theme)
    @theme = theme
    initialize_bitmaps   # Intentionally first
    @reel_size = [@overlay_bitmap.width, @overlay_bitmap.height]
    @viewport = Viewport.new(x, y, *@reel_size)
    @viewport.z = 99_999
    super(@reel_size[0], @reel_size[1] + ICON_SIZE[1], @viewport)
    self.y = -ICON_SIZE[1]
    @reel_num = reel_num   # 1, 2, 3
    initialize_overlay
    initialize_icon_set
    @state = :stopped   # :stopped, :spinning, :stopping
    @slipping = 0   # How many icons to slip over while stopping
    @index = rand(@reel.length)
    refresh_icons
  end

  def initialize_bitmaps
    @icons_bitmap   = themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/images"))
    @overlay_bitmap = themed_animated_bitmap("Graphics/UI/Slot Machine/ReelOverlay")
  end

  def initialize_overlay
    @overlay_sprite = BitmapSprite.new(*@reel_size, @viewport)
    @overlay_sprite.z = 100
    @overlay_sprite.draw_image(@overlay_bitmap, 0, 0)
  end

  # Icons later in the array are further up the reel, appearing later as the
  # reel scrolls down.
  def initialize_icon_set
    @reel = ICON_SETS[@reel_num].clone
  end

  def dispose
    @overlay_sprite.dispose
    super
    @icons_bitmap.dispose
    @overlay_bitmap.dispose
  end

  #---------------------------------------------------------------------------

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  #---------------------------------------------------------------------------

  def start_spinning
    @state = :spinning
    @spin_timer_start = System.uptime
    @initial_index = @index
    @previous_index = @index
  end

  def slip_and_stop_spinning(slipping = 0)
    @state = :stopping
    @slipping = slipping
  end

  def stop_spinning
    @state = :stopped
    @slipping = 0
    self.y = -ICON_SIZE[1]
    refresh_icons
  end

  def spinning?
    return @state != :stopped
  end

  def stopping?
    return @state == :stopping
  end

  def shown_icons
    ret = []
    3.times do |i|
      num = @index - 1 - i
      num += @reel.length if num < 0
      ret.push(@reel[num])
    end
    return ret   # [top, middle, bottom]
  end

  #---------------------------------------------------------------------------

  def refresh_icons
    self.bitmap.clear
    4.times do |i|
      num = @index - i
      num += @reel.length if num < 0
      self.bitmap.blt(0, i * ICON_SIZE[1], @icons_bitmap.bitmap,
                      Rect.new(ICON_POSITION[@reel[num]] * ICON_SIZE[0], 0, *ICON_SIZE))
    end
  end

  def update_spinning
    total_moved_distance = (System.uptime - @spin_timer_start) * SPIN_SPEED
    index_offset = (total_moved_distance / ICON_SIZE[1]).to_i
    self.y = total_moved_distance - (index_offset * ICON_SIZE[1]) - ICON_SIZE[1]
    new_index = (@initial_index + index_offset) % @reel.length
    return if new_index == @index
    @index = new_index
    refresh_icons
    return if @state != :stopping
    if @slipping == 0
      stop_spinning
    else
      @slipping -= 1
    end
  end

  def update
    update_spinning if spinning?
  end
end

#===============================================================================
#
#===============================================================================
class UI::SlotMachineScore < BitmapSprite
  attr_reader :value

  DIGIT_SIZE = [14, 22]
  MAX_DIGITS = Settings::MAX_COINS.to_s.length

  def initialize(x, y, value, theme, viewport)
    super(DIGIT_SIZE[0] * MAX_DIGITS, DIGIT_SIZE[1], viewport)
    self.x = x
    self.y = y
    self.z = 100
    @theme = theme
    initialize_bitmaps
    self.value = value
  end

  def initialize_bitmaps
    @numbers_bitmap = themed_animated_bitmap("Graphics/UI/Slot Machine/numbers")
  end

  def dispose
    super
    @numbers_bitmap.dispose
  end

  #---------------------------------------------------------------------------

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  def value=(value)
    @value = value
    @value = Settings::MAX_COINS if @value > Settings::MAX_COINS
    refresh
  end

  def refresh
    self.bitmap.clear
    @value.to_s.split('').reverse.each_with_index do |digit, i|
      self.bitmap.blt(DIGIT_SIZE[0] * (MAX_DIGITS - 1 - i), 0,
                      @numbers_bitmap.bitmap, Rect.new(digit.to_i * DIGIT_SIZE[0], 0, *DIGIT_SIZE))
    end
  end
end

#===============================================================================
#
#===============================================================================
class UI::SlotMachineDisplay < IconSprite
  DISPLAY_SIZE           = [152, 208]
  DEFAULT_TIME_PER_FRAME = 0.25   # In seconds
  TIME_PER_FRAME         = {
    :insert_coins   => 0.4,
    :insert_or_spin => 0.4,
    :win            => 0.125
  }

  def initialize(x, y, theme, viewport)
    super(x, y, viewport)
    self.z = 100
    self.src_rect.set(0, 0, *DISPLAY_SIZE)
    @theme = theme
    initialize_bitmaps
    initialize_overlay
  end

  def initialize_bitmaps
    @bitmaps = {
      :insert_coins  => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/insert")),
      :press_to_spin => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/press")),
      :spinning      => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/stop")),
      :win           => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/win")),
      :bonus         => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/bonus")),
      :big_bonus     => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/big_bonus")),
      :lose          => themed_animated_bitmap(_INTL("Graphics/UI/Slot Machine/lose"))
    }
  end

  def initialize_overlay
    @overlay_sprite = IconSprite.new(self.x, self.y, self.viewport)
    @overlay_sprite.z = self.z + 1
    @overlay_sprite.src_rect.set(0, 0, *DISPLAY_SIZE)
  end

  def dispose
    super
    @overlay_sprite.dispose
    @bitmaps.each_value { |btmp| btmp&.dispose if btmp && !btmp.disposed? }
  end

  #-----------------------------------------------------------------------------

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  def mode=(value)
    return if @mode == value
    @mode = value
    case @mode
    when :insert_coins, :spinning, :win, :lose
      self.bitmap = @bitmaps[@mode].bitmap
      @overlay_sprite.bitmap = nil
    when :insert_or_spin
      self.bitmap = @bitmaps[:insert_coins].bitmap
      @overlay_sprite.bitmap = @bitmaps[:press_to_spin].bitmap
    when :bonus_win
      self.bitmap = @bitmaps[:win].bitmap
      @overlay_sprite.bitmap = @bitmaps[:bonus].bitmap
    when :big_bonus_win
      self.bitmap = @bitmaps[:win].bitmap
      @overlay_sprite.bitmap = @bitmaps[:big_bonus].bitmap
    end
    self.src_rect.width = DISPLAY_SIZE[0]
    @overlay_sprite.src_rect.width = DISPLAY_SIZE[0]
    @main_frame_count = self.bitmap.width / self.src_rect.width
    @overlay_frame_count = (@overlay_sprite.bitmap) ? (@overlay_sprite.bitmap.width / @overlay_sprite.src_rect.width) : 1
    @time_per_frame = TIME_PER_FRAME[@mode] || DEFAULT_TIME_PER_FRAME
    @timer_start = System.uptime
  end

  def update
    super
    @overlay_sprite.update
    if @main_frame_count > 1
      new_frame = ((System.uptime - @timer_start) / @time_per_frame).to_i % @main_frame_count
      self.src_rect.x = new_frame * DISPLAY_SIZE[0]
    end
    if @overlay_frame_count > 1
      new_frame = ((System.uptime - @timer_start) / @time_per_frame).to_i % @overlay_frame_count
      @overlay_sprite.src_rect.x = new_frame * DISPLAY_SIZE[0]
    end
  end
end

#===============================================================================
#
#===============================================================================
class UI::SlotMachineVisuals < UI::BaseVisuals
  attr_reader :wager

  GRAPHICS_FOLDER = "Slot Machine/"   # Subfolder in Graphics/UI
  REELS_COUNT     = 3
  MAX_WAGER       = 3

  def initialize(theme)
    @theme = theme
    @wager = 0
    super()
  end

  def initialize_sprites
    # Corner lights
    2.times do |i|
      add_icon_sprite(:"light_#{i}", 16 + (i * 224), 32,
                      graphics_folder + themed_filename("lights"))
      @sprites[:"light_#{i}"].mirror = true if i == 1
      @sprites[:"light_#{i}"].visible = false
    end
    # Reels and buttons
    REELS_COUNT.times do |i|
      @sprites[:"reel_#{i}"] = UI::SlotMachineReel.new(64 + (80 * i), 112, i, @theme)
      add_icon_sprite(:"reel_button_#{i}", 68 + (80 * i), 260,
                      graphics_folder + themed_filename("button"))
      @sprites[:"reel_button_#{i}"].visible = false
    end
    # Row lights
    5.times do |i|
      filename = sprintf("line%1d%s", i + 1 - (i / 2), (i >= 3) ? ((i == 3) ? "a" : "b") : "")
      add_icon_sprite(:"row_#{i}", 2, [170, 122, 218, 82, 82][i],
                      graphics_folder + themed_filename(filename))
      @sprites[:"row_#{i}"].visible = false
    end
    # Credit
    @sprites[:credit_number] = UI::SlotMachineScore.new(360, 66, $player.coins, @theme, @viewport)
    # Payout
    @sprites[:payout_number] = UI::SlotMachineScore.new(438, 66, 0, @theme, @viewport)
    # Digital display
    @sprites[:info] = UI::SlotMachineDisplay.new(358, 96, @theme, @viewport)
    @sprites[:info].mode = :insert_coins
  end

  #-----------------------------------------------------------------------------

  def themed_filename(filename)
    return filename_with_appendix(filename, "_#{@theme}")
  end

  def background_filename
    return themed_filename(self.class::BACKGROUND_FILENAME)
  end

  # Returns left, middle, right reels in order [top, middle, bottom].
  def reels
    ret = []
    REELS_COUNT.times { |i| ret.push(@sprites[:"reel_#{i}"].shown_icons) }
    return ret
  end

  def reel_layout_and_index(reel_number)
    return [@sprites[:"reel_#{reel_number}"].reel, @sprites[:"reel_#{reel_number}"].index]
  end

  #-----------------------------------------------------------------------------

  def start_spinning
    REELS_COUNT.times { |i| @sprites[:"reel_#{i}"].start_spinning }
    @sprites[:info].mode = :spinning
  end

  def next_reel_to_stop
    ret = -1
    REELS_COUNT.times do |i|
      next if !@sprites[:"reel_#{i}"].spinning? || @sprites[:"reel_#{i}"].stopping?
      ret = i
      break
    end
    return ret
  end

  def stop_next_reel(slipping)
    index = next_reel_to_stop
    return if index < 0
    @sprites[:"reel_#{index}"].slip_and_stop_spinning(slipping)
    @sprites[:"reel_button_#{index}"].visible = true
  end

  def spinning?
    ret = false
    REELS_COUNT.times { |i| ret ||= @sprites[:"reel_#{i}"].spinning? }
    return ret
  end

  def any_reel_stopping?
    ret = false
    REELS_COUNT.times { |i| ret ||= @sprites[:"reel_#{i}"].stopping? }
    return ret
  end

  #-----------------------------------------------------------------------------

  def win(won_rows, payout, bonus = 0)
    @winning_rows = won_rows
    @sprites[:payout_number].value = payout
    if bonus > 0
      @sprites[:info].mode = (bonus > 1) ? :big_bonus_win : :bonus_win
      pbMEPlay(:slot_machine_big_win)
    else
      @sprites[:info].mode = :win
      pbMEPlay(:slot_machine_win)
    end
    @winning = true
    wait(3)
  end

  def lose
    pbMEPlay(:slot_machine_lose)
    @sprites[:info].mode = :lose
    wait(2)
  end

  def payout
    if @sprites[:payout_number].value > 0
      timer_start = System.uptime
      last_paid_tick = -1
      loop do
        break if @sprites[:payout_number].value <= 0
        Graphics.update
        Input.update
        update_visuals
        this_tick = ((System.uptime - timer_start) * 10).to_i   # Pay out 1 coin every 1/10 seconds
        if this_tick != last_paid_tick
          amt = [(@sprites[:payout_number].value / 10.0).ceil, 1].max   # Speeds up large payouts
          if @sprites[:payout_number].value > amt
            pbSEPlay(:slot_machine_payout_coin)
          else
            pbSEPlay(:slot_machine_payout_last_coin)
          end
          @sprites[:payout_number].value -= amt
          @sprites[:credit_number].value += amt
          last_paid_tick = this_tick
        end
        if Input.trigger?(Input::USE) || @sprites[:credit_number].value == Settings::MAX_COINS
          @sprites[:credit_number].value += @sprites[:payout_number].value
          @sprites[:payout_number].value = 0
        end
      end
      wait(1)
    end
    @winning = false
    @winning_rows = nil
    # Unpress all on-screen buttons
    REELS_COUNT.times { |i| @sprites[:"reel_button_#{i}"].visible = false }
  end

  # Cause a replay to happen (auto-wager the maximum amount).
  def replay
    @wager = MAX_WAGER
    refresh_wager
  end

  #-----------------------------------------------------------------------------

  def refresh_at_start_of_round
    @wager = 0
    # Hide all row highlights
    5.times { |i| @sprites[:"row_#{i}"].visible = false }
    # Turn off lights
    2.times { |i| @sprites[:"light_#{i}"].visible = false }
    # Set display's mode
    @sprites[:info].mode = :insert_coins
  end

  def refresh_wager
    5.times do |i|
      @sprites[:"row_#{i}"].visible = (@wager > 0 && @wager > i - (i / 2))
    end
  end

  #-----------------------------------------------------------------------------

  def update_visuals
    super
    return if !@winning
    frame = (System.uptime * 8).to_i % 8
    # Animate corner lights
    2.times do |i|
      @sprites[:"light_#{i}"].visible = true
      @sprites[:"light_#{i}"].src_rect.set(0, 26 * (frame % 4), 96, 26)
    end
    # Flash winning rows
    5.times do |i|
      @sprites[:"row_#{i}"].visible = (@winning_rows.include?(i) && frame.even?)
    end
  end

  #-----------------------------------------------------------------------------

  # Insert coins and start spinning or quit.
  def navigate
    refresh_at_start_of_round
    ret = super
  end

  def update_input
    # Check for interaction
    if Input.trigger?(Input::DOWN)
      return update_interaction(Input::DOWN)
    elsif Input.trigger?(Input::USE)
      return update_interaction(Input::USE)
    elsif Input.trigger?(Input::BACK)
      return update_interaction(Input::BACK)
    end
    return nil
  end

  def update_interaction(input)
    case input
    when Input::DOWN
      if @wager < MAX_WAGER
        pbSEPlay(:slot_machine_insert_coin)
        @wager += 1
        @sprites[:credit_number].value -= 1
        refresh_wager
        @sprites[:info].mode = :insert_or_spin
        return :spin if @wager == MAX_WAGER   # Auto-start spinning after 3rd coin inputted
        return :spin if @sprites[:credit_number].value == 0   # Can't wager any more
      end
    when Input::USE
      return :spin if @wager > 0
    when Input::BACK
      return :quit if @wager == 0
    end
  end

  #-----------------------------------------------------------------------------

  def navigate_spinning
    loop do
      Graphics.update
      Input.update
      update_visuals
      break if !spinning?
      next if any_reel_stopping?
      break if update_input_spinning
    end
  end

  def update_input_spinning
    # Check for interaction
    if Input.trigger?(Input::USE)
      return update_interaction_spinning(Input::USE)
    end
    return false
  end

  def update_interaction_spinning(input)
    case input
    when Input::USE
      pbSEPlay(:slot_machine_stop_reel)
      return true
    end
    return false
  end
end

#===============================================================================
#
#===============================================================================
class UI::SlotMachine < UI::BaseScreen
  ACTIONS = HandlerHash.new
  WIN_RATES = [   # [win, super win (match 7s), chance to enter streak] all out of 256
    [53, 2, 1],
    [50, 5, 1]
  ]
  STREAK_LENGTH = 60
  PAYOUT_RATES = [20, 15]   # Chance to win is 1/this.
  MAX_SLIPPING = 4

  def initialize(odds_set = 0, theme = nil)
    @odds_set = odds_set
    @win_chance          = WIN_RATES[@odds_set][0]
    @super_win_chance    = WIN_RATES[@odds_set][1]
    @enter_streak_chance = WIN_RATES[@odds_set][2]
    @theme = theme
    @outcome = :lose   # :lose, :win, :super_win
    @streak_counter = 0   # Set to STREAK_LENGTH upon entering streak
    super()
  end

  def initialize_visuals
    @visuals = UI::SlotMachineVisuals.new(@theme)
  end

  #-----------------------------------------------------------------------------

  def credit
    return @visuals.sprites[:credit_number].value
  end

  def wager
    return @visuals.wager
  end

  def reel_layout_and_index(reel_number)
    return @visuals.reel_layout_and_index(reel_number)
  end

  # Returns the displayed icons on the reels.
  def reels
    return @visuals.reels
  end

  def next_reel_to_stop
    return @visuals.next_reel_to_stop
  end

  #-----------------------------------------------------------------------------

  ACTIONS.add(:spin, {
    :effect => proc { |screen|
      screen.start_spinning
      next nil
    }
  })

  def start_spinning
    @outcome = decide_outcome
    if $DEBUG
      echoln _INTL("Wagered {1} coin(s). Outcome will be: {2}", wager, @outcome)
    end
    @visuals.start_spinning
    loop do
      @visuals.navigate_spinning
      break if !@visuals.spinning?
      # Stopping a reel
      reel_to_stop = next_reel_to_stop
      if reel_to_stop >= 0
        slipping = calculate_slipping_for_reel(reel_to_stop)
        @visuals.stop_next_reel(slipping)
      end
    end
    change_score
  end

  def decide_outcome
    if $DEBUG && Input.press?(Input::CTRL)
      return :super_win if Input.press?(Input::SHIFT)
      return :win
    end
    rndm = rand(256)
    return :super_win if rndm < @super_win_chance
    return :win if rndm < @super_win_chance + @win_chance
    return :win if @streak_counter > 0
    return :lose
  end

  # NOTE: Checks in here for the first 2 reels don't care about the wager, and
  #       will check for matching icons assuming a maximum wager. This means
  #       making a maximum wager is better even beyond it counting diagonals.
  def calculate_slipping_for_reel(reel_number)
    layout, index = reel_layout_and_index(reel_number)
    ret = MAX_SLIPPING
    case reel_number
    when 0
      case @outcome
      when :super_win
        # Slip until there is a 7 shown
        seven_on_screen = false
        3.times do |i|
          check_index = (index - i) % layout.length
          seven_on_screen ||= [:red7, :blue7].include?(layout[check_index])
        end
        if seven_on_screen
          ret = 0
        else
          MAX_SLIPPING.times do |i|
            check_index = (index - 1 + i) % layout.length
            next if ![:red7, :blue7].include?(layout[check_index])
            ret = i
            break
          end
        end
      when :win
        # Slip until the middle icon isn't cherries
        MAX_SLIPPING.times do |i|
          check_index = (index - 1 + i) % layout.length
          next if layout[check_index] == :cherries
          ret = i
          break
        end
      when :lose
        # Slip until there isn't a cherries displayed
        MAX_SLIPPING.times do |i|
          cherries_on_screen = false
          3.times do |row|
            check_index = (index - row + i) % layout.length
            cherries_on_screen ||= (layout[check_index] == :cherries)
          end
          next if cherries_on_screen
          ret = i
          break
        end
      end
    when 1
      displayed0 = reels[0]
      case @outcome
      when :super_win
        # Slip until a 7 lines up with a 7 in reel 1
        row7 = displayed0.index(:red7)
        row7 ||= displayed0.index(:blue7)
        if row7
          MAX_SLIPPING.times do |i|
            check_index = (index - row7 + i) % layout.length
            next if ![:red7, :blue7].include?(layout[check_index])
            ret = i
            break
          end
        end
      when :win, :lose
        # Slip until an icon matches up with one in reel 1
        # NOTE: Matching icons also happens if you're supposed to lose, because
        #       that will tease you with a possible match only to break it with
        #       the last reel.
        MAX_SLIPPING.times do |i|
          found_match = false
          3.times do |row|
            check_index = (index - row + i) % layout.length
            if row == 1
              next if !displayed0.include?(layout[check_index])   # Also checking diagonals
            else
              next if layout[check_index] != displayed0[row]
            end
            ret = i
            found_match = true
            break
          end
          break if found_match
        end
      end
    when 2
      displayed0 = reels[0]
      displayed1 = reels[1]
      found_match = false
      if @outcome == :super_win
        # Slip until 777 is matched (of any color combo)
        MAX_SLIPPING.times do |i|
          check_reel = []
          3.times do |row|
            check_index = (index - row + i) % layout.length
            check_reel.push(layout[check_index])
          end
          each_row([displayed0, displayed1, check_reel]) do |row, icons|
            next if !icons.all? { |icon| [:red7, :blue7].include?(icon) }
            ret = i
            found_match = true
            break
          end
          break if found_match
        end
      end
      if !found_match && [:super_win, :win].include?(@outcome)
        # Slip until any triple is matched (except ones involving any 7)
        MAX_SLIPPING.times do |i|
          check_reel = []
          3.times do |row|
            check_index = (index - row + i) % layout.length
            check_reel.push(layout[check_index])
          end
          # Next if 777 is matched (of any color combo)
          skip_7s = false
          each_row([displayed0, displayed1, check_reel]) do |row, icons|
            next if !icons.all? { |icon| [:red7, :blue7].include?(icon) }
            skip_7s = true
            break
          end
          next if skip_7s
          # Check for other triples
          each_row([displayed0, displayed1, check_reel]) do |row, icons|
            next if icons.uniq.length != 1
            ret = i
            found_match = true
            break
          end
          break if found_match
        end
      end
      if @outcome == :lose
        # Slip until no matches
        MAX_SLIPPING.times do |i|
          check_reel = []
          3.times do |row|
            check_index = (index - row + i) % layout.length
            check_reel.push(layout[check_index])
          end
          found_match = false
          each_row([displayed0, displayed1, check_reel]) do |row, icons|
            found_match = true if icons.uniq.length == 1
            found_match = true if icons.all? { |icon| [:red7, :blue7].include?(icon) }
            break if found_match
          end
          next if found_match
          ret = i
          break
        end
      end
    end
    return ret
  end

  def change_score
    @replay = false
    @bonus = 0
    payout = 0
    won_rows = []
    # Calculate payout
    each_row do |row, icons|
      score_for_row = score_row(icons)
      next if score_for_row == 0   # -1 is replay which counts as a win
      won_rows.push(row)
      payout += score_for_row if score_for_row > 0
    end
    if won_rows.empty?
      if $DEBUG
        if @outcome == :lose
          echoln _INTL("Lost...")
        else
          echoln _INTL("Couldn't make the reels win. Lost...")
        end
      end
      @visuals.lose
      randommly_enter_winning_streak
      return
    end
    if $DEBUG
      echoln _INTL("Couldn't make the reels lose somehow, so won!") if @outcome == :lose
      echoln _INTL("Won {1} coins!", payout) if payout > 0
      echoln _INTL("Matched 3 Replay symbols! Spinning again with maximum wager.") if @replay
    end
    @visuals.win(won_rows, payout, @bonus)
    @visuals.payout
    # Change winning streak
    if @streak_counter > 0
      @streak_counter -= 1
      end_winning_streak if @streak_counter == 0 ||
                            payout >= 90 && rand(2) == 0   # 50% chance to break streak
    else
      randommly_enter_winning_streak if payout < 90
    end
  end

  def score_row(icons)
    # 3 of a kind
    if icons.uniq.length == 1
      case icons[0]
      when :low1, :low2   # Magnemite, Shellder
        return 8
      when :high1, :high2   # Pikachu, Psyduck
        return 15
      when :red7, :blue7
        @bonus = 2 if @bonus < 2
        return 300
      when :replay
        @replay = true
        return -1
      end
    end
    # Multi-color 777
    if icons.all? { |icon| [:red7, :blue7].include?(icon) }
      @bonus = 1 if @bonus < 1
      return 90
    end
    # Cherries
    if icons[0] == :cherries
      return (icons[1] == :cherries) ? 4 : 2
    end
    return 0
  end

  # Yields row number and 3 icons in an array for each row that has been wagered
  # on.
  def each_row(icons = nil)
    icons ||= reels
    if wager >= 1
      yield 0, [icons[0][1], icons[1][1], icons[2][1]]
    end
    if wager >= 2
      yield 1, [icons[0][0], icons[1][0], icons[2][0]]
      yield 2, [icons[0][2], icons[1][2], icons[2][2]]
    end
    if wager >= 3
      yield 3, [icons[0][0], icons[1][1], icons[2][2]]
      yield 4, [icons[0][2], icons[1][1], icons[2][0]]
    end
  end

  def randommly_enter_winning_streak
    return if rand(256) >= @enter_streak_chance && !Input.press?(Input::CTRL)
    @streak_counter = STREAK_LENGTH
    if $DEBUG
      echoln _INTL("Entered winning streak! The next {1} spins will try to win.", @streak_counter)
      echoln _INTL("Each super win has a 50%% chance to immediately end the winning streak.")
    end
  end

  def end_winning_streak
    @streak_counter = 0
    echoln _INTL("Winning streak has ended.") if $DEBUG
  end

  #-----------------------------------------------------------------------------

  def main
    start_screen
    if $DEBUG
      divider_length = _INTL("Slot Machine").length
      echoln ""
      echoln "=" * divider_length
      echoln _INTL("Slot Machine")
      echoln "=" * divider_length
      echoln _INTL("As spinning starts, hold Ctrl to win or Ctrl + Shift to win big.")
      echoln _INTL("This machine uses odds set {1} (0=regular, 1=lucky).", @odds_set)
      echoln _INTL("Win big chance: {1}/256 = {2}%%", @super_win_chance, sprintf("%.2f", @super_win_chance / 2.56))
      echoln _INTL("Win chance:     {1}/256 = {2}%%", @win_chance, sprintf("%.2f", @win_chance / 2.56))
      echoln _INTL("Lose chance:    {1}/256 = {2}%%", 256 - @win_chance - @super_win_chance,
                   sprintf("%.2f", (256 - @win_chance - @super_win_chance) / 2.56))
      echoln _INTL("Chance to start a winning streak after a win: {1}/256 = {2}%%",
                   @enter_streak_chance, sprintf("%.2f", @enter_streak_chance / 2.56))
      echoln "=" * divider_length
    end
    loop do
      break if on_start_main_loop
      if @replay
        @visuals.replay
        command = :spin
      else
        command = @visuals.navigate
        break if command == :quit
      end
      command = perform_action(command)
      break if command == :quit
      break if @disposed
    end
    update_coins
    end_screen
    if $DEBUG
      echoln "=" * divider_length
      echoln ""
    end
  end

  def on_start_main_loop
    if credit == Settings::MAX_COINS
      show_message(_INTL("You've got {1} Coins.", Settings::MAX_COINS.to_s_formatted))
      return true
    elsif $player.coins == 0
      show_message(_INTL("You've run out of Coins.\nGame over!"))
      return true
    end
    return false
  end

  def update_coins
    old_coins = $player.coins
    $player.coins = credit
    # Update stats
    if $player.coins > old_coins
      $stats.coins_won += $player.coins - old_coins
    elsif $player.coins < old_coins
      $stats.coins_lost += old_coins - $player.coins
    end
  end
end

#===============================================================================
#
#===============================================================================
# odds_set determines which set of numbers in UI::SlotMachine::WIN_RATES to use
# to calculate win chances.
# theme is a string tacked on to the end of a Slot Machine graphic's filename
# after an underscore.
def pbSlotMachine(odds_set = 0, theme = nil)
  if !$bag.has?(:COINCASE)
    pbMessage(_INTL("It's a Slot Machine."))
  elsif $player.coins == 0
    pbMessage(_INTL("You don't have any Coins to play!"))
  elsif $player.coins == Settings::MAX_COINS
    pbMessage(_INTL("Your Coin Case is full!"))
  else
    pbFadeOutIn { UI::SlotMachine.new(odds_set, theme).main }
  end
end
