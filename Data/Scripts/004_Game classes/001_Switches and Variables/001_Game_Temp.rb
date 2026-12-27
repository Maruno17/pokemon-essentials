#===============================================================================
# ** Game_Temp
#-------------------------------------------------------------------------------
#  This class handles temporary data that is not included with save data.
#  Refer to "$game_temp" for the instance of this class.
#===============================================================================
class Game_Temp
  # Flags requesting something to happen
  attr_accessor :menu_calling             # menu calling flag
  attr_accessor :ready_menu_calling       # ready menu calling flag
  attr_accessor :debug_calling            # debug calling flag
  attr_accessor :interact_calling         # EventHandlers.trigger(:on_player_interact) flag
  attr_accessor :battle_abort             # battle flag: interrupt (unused)
  attr_accessor :title_screen_calling     # return to title screen flag
  attr_accessor :common_event_id          # common event ID to start
  attr_accessor :field_move_to_use
  attr_accessor :field_move_user
  # Flags indicating something is happening
  attr_accessor :in_menu                  # menu is open
  attr_accessor :in_storage               # in-Pokémon storage flag
  attr_accessor :in_battle                # in-battle flag
  attr_reader   :message_window_showing   # message window showing
  attr_accessor :ending_surf              # jumping off surf base flag
  attr_accessor :surf_base_coords         # [x, y] while jumping on/off, or nil
  attr_accessor :in_mini_update           # performing mini update flag
  attr_accessor :script_runners           # interpreters/move routes running a command
  # Battle
  attr_accessor :battleback_name          # battleback file name
  attr_accessor :force_single_battle      # force next battle to be 1v1 flag
  attr_accessor :waiting_trainer          # [trainer, event ID] or nil
  attr_accessor :last_battle_record       # record of actions in last recorded battle
  # Player transfers
  attr_accessor :player_transferring      # player place movement flag
  attr_accessor :player_new_map_id        # player destination: map ID
  attr_accessor :player_new_x             # player destination: x-coordinate
  attr_accessor :player_new_y             # player destination: y-coordinate
  attr_accessor :player_new_direction     # player destination: direction
  attr_accessor :fly_destination          # [map ID, x, y] or nil
  # Transitions
  attr_accessor :transition_processing    # transition processing flag
  attr_accessor :transition_name          # transition file name
  attr_accessor :background_bitmap
  attr_accessor :fadestate                # for sprite hashes
  # Other
  attr_accessor :menu_beep                # menu: play sound effect flag
  attr_accessor :menu_last_choice         # pause menu: index of last selection
  attr_accessor :memorized_bgm            # set when trainer intro BGM is played
  attr_accessor :memorized_bgm_position   # set when trainer intro BGM is played
  attr_accessor :darkness_sprite          # DarknessSprite or nil
  attr_accessor :mart_prices

  def initialize
    # Flags requesting something to happen
    @menu_calling           = false
    @ready_menu_calling     = false
    @debug_calling          = false
    @interact_calling       = false
    @battle_abort           = false
    @title_screen_calling   = false
    @common_event_id        = 0
    # Flags indicating something is happening
    @in_menu                = false
    @in_storage             = false
    @in_battle              = false
    @message_window_showing = false
    @ending_surf            = false
    @in_mini_update         = false
    @script_runners         = []
    # Battle
    @battleback_name        = ""
    @force_single_battle    = false
    # Player transfers
    @player_transferring    = false
    @player_new_map_id      = 0
    @player_new_x           = 0
    @player_new_y           = 0
    @player_new_direction   = 0
    # Transitions
    @transition_processing  = false
    @transition_name        = ""
    @fadestate              = 0
    # Other
    @menu_beep              = false
    @memorized_bgm          = nil
    @memorized_bgm_position = 0
    @menu_last_choice       = 0
    @mart_prices            = {}
  end

  def clear_mart_prices
    @mart_prices = {}
  end

  def message_window_showing=(value)
    @message_window_showing = value
    @message_window_runner = @script_runners.last   # What opened the message window
  end

  # Runs some code for an interpreter or a move route, which won't continue until
  # the code has finished, even if the code updates the map (e.g. because it shows
  # a message or waits).
  def run_script_for(runner)
    old_in_mini_update = @in_mini_update
    old_message_window_showing = @message_window_showing
    old_message_window_runner = @message_window_runner
    @script_runners.push(runner)
    begin
      return yield
    ensure
      @script_runners.pop
      # The code may have reset these while another event's message is showing
      if old_in_mini_update
        @in_mini_update = true
        if old_message_window_showing &&
           (!old_message_window_runner || @script_runners.include?(old_message_window_runner))
          @message_window_showing = true
          @message_window_runner = old_message_window_runner
        end
      end
    end
  end
end
