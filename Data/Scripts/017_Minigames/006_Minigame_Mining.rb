#===============================================================================
# "Mining" mini-game.
# By Maruno.
#-------------------------------------------------------------------------------
# Run with:      pbMiningGame(theme = nil)
# e.g.
#                pbMiningGame
#                pbMiningGame("blue")
#
# theme is a string tacked on to the end of a Mining Game graphic's filename
# after an underscore.
#===============================================================================
Settings::AUDIO_SE_FILES[:mining_start]          = "Mining ping"
Settings::AUDIO_SE_FILES[:mining_end]            = "Mining collapse"
Settings::AUDIO_SE_FILES[:mining_cursor]         = "Mining cursor"
Settings::AUDIO_SE_FILES[:mining_change_tool]    = "Mining tool change"
Settings::AUDIO_SE_FILES[:mining_use_pick]       = "Mining pick"
Settings::AUDIO_SE_FILES[:mining_use_hammer]     = "Mining hammer"
Settings::AUDIO_SE_FILES[:mining_hit_iron]       = "Mining iron"
Settings::AUDIO_SE_FILES[:mining_partial_reveal] = "Mining reveal"
Settings::AUDIO_SE_FILES[:mining_full_reveal]    = "Mining reveal full"
Settings::AUDIO_SE_FILES[:mining_revealed_all]   = "Mining found all"

#===============================================================================
#
#===============================================================================
class UI::MiningGameCounter < BitmapSprite
  attr_reader :value

  SEGMENT_WIDTH     = 48
  END_SEGMENT_WIDTH = SEGMENT_WIDTH * 2
  HITS_IN_SEGMENT   = 6   # How many frames depict the end of the bar
  HITS_PER_FRAME    = 4
  BAR_SIZE          = [416, 52]

  def initialize(x, y, theme, viewport)
    @theme = theme
    @viewport = viewport
    @x = x
    @y = y
    super(*BAR_SIZE, @viewport)
    @value = 0
    initialize_bitmaps
    refresh
  end

  def initialize_bitmaps
    @bar_bitmap = themed_animated_bitmap("Graphics/UI/Mining/cracks")
  end

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  def dispose
    super
    @bar_bitmap.dispose
  end

  #-----------------------------------------------------------------------------

  def value=(new_value)
    return if @value == new_value
    @value = new_value
    refresh
  end

  def refresh
    self.bitmap.clear
    hits_to_show = @value / HITS_PER_FRAME
    start_x = BAR_SIZE[0]
    loop do
      break if hits_to_show <= HITS_IN_SEGMENT
      start_x -= SEGMENT_WIDTH
      self.bitmap.blt(start_x, 0, @bar_bitmap.bitmap, Rect.new(0, 0, SEGMENT_WIDTH, BAR_SIZE[1]))
      hits_to_show -= HITS_IN_SEGMENT
    end
    start_x -= END_SEGMENT_WIDTH
    if hits_to_show > 0
      self.bitmap.blt(start_x, 0, @bar_bitmap.bitmap,
                      Rect.new(0, hits_to_show * BAR_SIZE[1], END_SEGMENT_WIDTH, BAR_SIZE[1]))
    end
  end
end

#===============================================================================
#
#===============================================================================
class UI::MiningGameCursor < BitmapSprite
  attr_reader   :position
  attr_accessor :mode

  HIT_FRAME_DURATION = 0.05   # In seconds
  TOOL_POSITIONS = [[1, 0], [1, 1], [1, 1], [0, 0], [0, 0],
                    [0, 2], [0, 2], [0, 0], [0, 0], [0, 2], [0, 2]]   # Graphic, position

  # mode is one of: :pick, :hammer
  def initialize(x_pos, y_pos, mode, theme, viewport)
    @theme = theme
    @viewport = viewport
    super(Graphics.width, Graphics.height, @viewport)
    @position = [x_pos, y_pos]
    @offset   = UI::MiningGameVisuals::BOARD_POSITION.clone
    @mode     = mode
    @hit      = 0   # :normal, :hit_item, :hit_iron
    initialize_bitmaps
    refresh
  end

  def initialize_bitmaps
    @cursor_bitmap   = themed_animated_bitmap("Graphics/UI/Mining/cursor")
    @tool_bitmap     = themed_animated_bitmap("Graphics/UI/Mining/tools")
    @hit_anim_bitmap = themed_animated_bitmap("Graphics/UI/Mining/hits")
  end

  def dispose
    super
    @cursor_bitmap.dispose
    @tool_bitmap.dispose
    @hit_anim_bitmap.dispose
  end

  #-----------------------------------------------------------------------------

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  def set_position(new_x, new_y)
    return if @position == [new_x, new_y]
    @position = [new_x, new_y]
    refresh
  end

  def set_tool(tool)
    @mode = tool
    refresh
  end

  def tool_index
    return UI::MiningGame::DAMAGE_PATTERNS.keys.index(@mode)
  end

  def animate(hit)
    @hit = hit   # :normal, :hit_item, :hit_iron
    @last_frame_drawn = -1
    @hit_timer_start = System.uptime
  end

  def end_animation
    @hit_timer_start = nil
    refresh
  end

  def animating?
    return !@hit_timer_start.nil?
  end

  #-----------------------------------------------------------------------------

  def refresh
    self.bitmap.clear
    return if animating?
    pos_x = (@position[0] * UI::MiningGameTile::TILE_SIZE[0]) + @offset[0]
    pos_y = (@position[1] * UI::MiningGameTile::TILE_SIZE[1]) + @offset[1]
    self.bitmap.blt(pos_x, pos_y, @cursor_bitmap.bitmap,
                    Rect.new(tool_index * UI::MiningGameTile::TILE_SIZE[0], 0, *UI::MiningGameTile::TILE_SIZE))
  end

  def refresh_animation(hit_frame)
    pos_x = (@position[0] * UI::MiningGameTile::TILE_SIZE[0]) + @offset[0]
    pos_y = (@position[1] * UI::MiningGameTile::TILE_SIZE[1]) + @offset[1]
    pos_y -= 64
    tool_x = pos_x
    tool_y = pos_y
    case TOOL_POSITIONS[hit_frame][1]
    when 1
      tool_x -= 8
      tool_y += 8
    when 2
      tool_x += 6
    end
    self.bitmap.clear
    # Draw impact
    if hit_frame < 5 && hit_frame.even?
      if @hit == :hit_iron
        self.bitmap.blt(pos_x - 64, pos_y, @hit_anim_bitmap.bitmap, Rect.new(160 * 2, 0, 160, 160))
      else
        self.bitmap.blt(pos_x - 64, pos_y, @hit_anim_bitmap.bitmap, Rect.new(160 * tool_index, 0, 160, 160))
      end
    end
    # Extra sparkle when hitting an item
    if @hit == :hit_item && hit_frame < 3
      self.bitmap.blt(pos_x - 64, pos_y, @hit_anim_bitmap.bitmap, Rect.new(160 * hit_frame, 160, 160, 160))
    end
    # Draw tool
    self.bitmap.blt(tool_x, tool_y, @tool_bitmap.bitmap,
                    Rect.new(96 * TOOL_POSITIONS[hit_frame][0], 96 * tool_index, 96, 96))
  end

  #-----------------------------------------------------------------------------

  def update
    if animating?
      hit_frame = ((System.uptime - @hit_timer_start) / HIT_FRAME_DURATION).to_i
      return if hit_frame == @last_frame_drawn
      if hit_frame >= TOOL_POSITIONS.length
        end_animation
      else
        @last_frame_drawn = hit_frame
        refresh_animation(hit_frame)
      end
    end
    super
  end
end

#===============================================================================
#
#===============================================================================
class UI::MiningGameTile < BitmapSprite
  attr_reader :layer

  TILE_SIZE = [32, 32]
  MAX_DEPTH = 6

  def initialize(theme, viewport)
    @theme = theme
    @viewport = viewport
    super(*TILE_SIZE, @viewport)
    @layer = 0
    initialize_bitmaps
    refresh
  end

  def initialize_bitmaps
    @tile_bitmap = themed_animated_bitmap("Graphics/UI/Mining/tiles")
  end

  def dispose
    super
    @tile_bitmap.dispose
  end

  #-----------------------------------------------------------------------------

  def themed_animated_bitmap(filename)
    if @theme && @theme != ""
      trial_filename = "#{filename}_#{@theme}"
      return AnimatedBitmap.new(trial_filename) if pbResolveBitmap(trial_filename)
    end
    return AnimatedBitmap.new(filename)
  end

  def layer=(value)
    return if @layer == value
    @layer = [[value, MAX_DEPTH].min, 0].max
    refresh
  end

  def refresh
    self.bitmap.clear
    return if @layer == 0
    self.bitmap.blt(0, 0, @tile_bitmap.bitmap, Rect.new(0, TILE_SIZE[1] * (@layer - 1), *TILE_SIZE))
  end
end

#===============================================================================
#
#===============================================================================
class UI::MiningGameVisuals < UI::BaseVisuals
  attr_reader :tool

  GRAPHICS_FOLDER = "Mining/"   # Subfolder in Graphics/UI
  BOARD_POSITION  = [0, 64]
  BOARD_WIDTH     = 13
  BOARD_HEIGHT    = 10
  ITEMS = [   # Item, filename, graphic x, graphic y, width, height, pattern
    # Spheres
    [:SMALLREDSPHERE, "items_spheres", 0, 0, 2, 2, [1, 1, 1, 1]],
    [:SMALLGREENSPHERE, "items_spheres", 3, 0, 2, 2, [1, 1, 1, 1]],
    [:SMALLBLUESPHERE, "items_spheres", 6, 0, 2, 2, [1, 1, 1, 1]],
    [:SMALLPRISMSPHERE, "items_spheres", 9, 0, 2, 2, [1, 1, 1, 1]],
    [:SMALLPALESPHERE, "items_spheres", 12, 0, 2, 2, [1, 1, 1, 1]],
    [:LARGEREDSPHERE, "items_spheres", 0, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:LARGEGREENSPHERE, "items_spheres", 3, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:LARGEBLUESPHERE, "items_spheres", 6, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:LARGEPRISMSPHERE, "items_spheres", 9, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:LARGEPALESPHERE, "items_spheres", 12, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    # Shards
    [:REDSHARD, "items_shards", 0, 0, 3, 3, [1, 1, 1, 1, 1, 0, 1, 1, 1]],
    [:YELLOWSHARD, "items_shards", 3, 0, 4, 3, [1, 0, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1]],
    [:BLUESHARD, "items_shards", 0, 3, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:GREENSHARD, "items_shards", 3, 3, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1]],
    # Evolution stones
    [:FIRESTONE, "items_evolution", 0, 0, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:THUNDERSTONE, "items_evolution", 3, 0, 3, 3, [0, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:WATERSTONE, "items_evolution", 6, 0, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:LEAFSTONE, "items_evolution", 9, 0, 3, 4, [0, 1, 0, 1, 1, 1, 1, 1, 1, 0, 1, 0]],
    [:LEAFSTONE, "items_evolution", 9, 4, 4, 3, [0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0]],
    [:MOONSTONE, "items_evolution", 0, 3, 2, 4, [1, 0, 1, 1, 1, 1, 0, 1]],
    [:MOONSTONE, "items_evolution", 2, 3, 4, 2, [0, 1, 1, 1, 1, 1, 1, 0]],
    [:SUNSTONE, "items_evolution", 6, 3, 3, 3, [0, 1, 0, 1, 1, 1, 1, 1, 1]],
    # Fossils
    [:HELIXFOSSIL, "items_fossils", 0, 0, 4, 4, [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:HELIXFOSSIL, "items_fossils", 4, 0, 4, 4, [1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1]],
    [:HELIXFOSSIL, "items_fossils", 8, 0, 4, 4, [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:HELIXFOSSIL, "items_fossils", 12, 0, 4, 4, [1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1]],
    [:DOMEFOSSIL, "items_fossils", 16, 0, 5, 4, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 0]],
    [:OLDAMBER, "items_fossils", 21, 0, 4, 4, [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0]],
    [:OLDAMBER, "items_fossils", 25, 0, 4, 4, [1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1]],
    [:ROOTFOSSIL, "items_fossils", 0, 4, 5, 5, [1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 1, 1, 0]],
    [:ROOTFOSSIL, "items_fossils", 5, 4, 5, 5, [0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 0]],
    [:ROOTFOSSIL, "items_fossils", 10, 4, 5, 5, [0, 1, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1]],
    [:ROOTFOSSIL, "items_fossils", 15, 4, 5, 5, [0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 0, 0]],
    [:CLAWFOSSIL, "items_fossils", 0, 9, 4, 5, [0, 0, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0]],
    [:CLAWFOSSIL, "items_fossils", 4, 9, 5, 4, [1, 1, 0, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1]],
    [:CLAWFOSSIL, "items_fossils", 9, 9, 4, 5, [0, 0, 1, 1, 0, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 0]],
    [:CLAWFOSSIL, "items_fossils", 13, 9, 5, 4, [1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, 1, 1]],
    [:SKULLFOSSIL, "items_fossils", 20, 4, 4, 4, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 0]],
    [:ARMORFOSSIL, "items_fossils", 24, 4, 5, 4, [0, 1, 1, 1, 0, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 0, 1, 1, 1, 0]],
    # Plates
    [:FLAMEPLATE, "items_plates", 0, 0, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:SPLASHPLATE, "items_plates", 4, 0, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:ZAPPLATE, "items_plates", 8, 0, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:MEADOWPLATE, "items_plates", 12, 0, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:ICICLEPLATE, "items_plates", 0, 3, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:FISTPLATE, "items_plates", 4, 3, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:TOXICPLATE, "items_plates", 8, 3, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:EARTHPLATE, "items_plates", 12, 3, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:SKYPLATE, "items_plates", 0, 6, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:MINDPLATE, "items_plates", 4, 6, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:INSECTPLATE, "items_plates", 8, 6, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:STONEPLATE, "items_plates", 12, 6, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:SPOOKYPLATE, "items_plates", 0, 9, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:DRACOPLATE, "items_plates", 4, 9, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:DREADPLATE, "items_plates", 8, 9, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:IRONPLATE, "items_plates", 12, 9, 4, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    # Weather stones
    [:HEATROCK, "items_weather", 0, 0, 4, 3, [1, 0, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:DAMPROCK, "items_weather", 4, 0, 3, 3, [1, 1, 1, 1, 1, 1, 1, 0, 1]],
    [:SMOOTHROCK, "items_weather", 0, 3, 4, 4, [0, 0, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0]],
    [:ICYROCK, "items_weather", 4, 3, 4, 4, [0, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1]],
    # Other
    [:EVERSTONE, "items", 0, 0, 4, 2, [1, 1, 1, 1, 1, 1, 1, 1]],
    [:HARDSTONE, "items", 4, 0, 2, 2, [1, 1, 1, 1]],
    [:HEARTSCALE, "items", 6, 0, 2, 2, [1, 0, 1, 1]],
    [:IRONBALL, "items", 8, 0, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:LIGHTCLAY, "items", 11, 0, 4, 4, [1, 0, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 0, 1, 0, 1]],
    [:MAXREVIVE, "items", 0, 2, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:ODDKEYSTONE, "items", 3, 2, 4, 4, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:OVALSTONE, "items", 7, 3, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    [:RAREBONE, "items", 10, 4, 3, 6, [1, 1, 1, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 1, 1]],
    [:RAREBONE, "items", 3, 6, 6, 3, [1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1]],
    [:REVIVE, "items", 0, 5, 3, 3, [0, 1, 0, 1, 1, 1, 0, 1, 0]],
    [:STARPIECE, "items", 0, 8, 3, 3, [0, 1, 0, 1, 1, 1, 0, 1, 0]]
  ]
  IRONS = [   # Filename, graphic x, graphic y, width, height, pattern
    ["irons", 0, 0, 1, 4, [1, 1, 1, 1]],
    ["irons", 1, 0, 2, 4, [1, 1, 1, 1, 1, 1, 1, 1]],
    ["irons", 3, 0, 4, 2, [1, 1, 1, 1, 1, 1, 1, 1]],
    ["irons", 3, 2, 4, 1, [1, 1, 1, 1]],
    ["irons", 7, 0, 3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1]],
    ["irons", 0, 5, 3, 2, [1, 1, 0, 0, 1, 1]],
    ["irons", 0, 7, 3, 2, [0, 1, 0, 1, 1, 1]],
    ["irons", 3, 5, 3, 2, [0, 1, 1, 1, 1, 0]],
    ["irons", 3, 7, 3, 2, [1, 1, 1, 0, 1, 0]],
    ["irons", 6, 3, 2, 3, [1, 0, 1, 1, 0, 1]],
    ["irons", 8, 3, 2, 3, [0, 1, 1, 1, 1, 0]],
    ["irons", 6, 6, 2, 3, [1, 0, 1, 1, 1, 0]],
    ["irons", 8, 6, 2, 3, [0, 1, 1, 1, 0, 1]]
  ]
  TEXT_WINDOWSKIN   = "speech ug 1"
  TEXT_COLOR_THEMES = {   # Themes not in DEFAULT_TEXT_COLOR_THEMES
    :text => [Color.new(255, 255, 255), Color.new(176, 160, 192)]
  }

  def initialize(theme)
    @theme = theme
    @tool = UI::MiningGame::DAMAGE_PATTERNS.keys.first   # :pick
    super()
  end

  def initialize_bitmaps
    ITEMS.each do |item|
      next if @bitmaps[:"items_#{item[1]}"]
      @bitmaps[:"items_#{item[1]}"] = AnimatedBitmap.new(graphics_folder + themed_filename(item[1]))
    end
    IRONS.each do |iron|
      next if @bitmaps[:"irons_#{iron[0]}"]
      @bitmaps[:"irons_#{iron[0]}"] = AnimatedBitmap.new(graphics_folder + themed_filename(iron[0]))
    end
  end

  def initialize_message_box
    super
    @sprites[:speech_box].setSkin(pbResolveBitmap("Graphics/Windowskins/" + TEXT_WINDOWSKIN) || "")
    @sprites[:speech_box].baseColor = TEXT_COLOR_THEMES[:text][0]
    @sprites[:speech_box].shadowColor = TEXT_COLOR_THEMES[:text][1]
  end

  def initialize_sprites
    # Item layer
    @sprites[:items] = BitmapSprite.new(BOARD_WIDTH * UI::MiningGameTile::TILE_SIZE[0],
                                        BOARD_HEIGHT * UI::MiningGameTile::TILE_SIZE[1],
                                        @viewport)
    @sprites[:items].x = BOARD_POSITION[0]
    @sprites[:items].y = BOARD_POSITION[1]
    @sprites[:items].z = 10
    # Hit crack bar
    @sprites[:hit_bar] = UI::MiningGameCounter.new(0, 4, @theme, @viewport)
    # Cursor
    @sprites[:cursor] = UI::MiningGameCursor.new(
      (BOARD_WIDTH - 1) / 2, (BOARD_HEIGHT - 1) / 2, @tool, @theme, @viewport
    )   # central position, pick
    @sprites[:cursor].z = 50
    # Tool button
    add_icon_sprite(:selected_tool, 434, 254,
                    graphics_folder + themed_filename("toolicons"))
    @sprites[:selected_tool].src_rect.set(0, 0, 68, 100)
    @sprites[:selected_tool].z = 100
    swap_tool(0)
    # Tiles
    BOARD_HEIGHT.times do |j|
      BOARD_WIDTH.times do |i|
        next if !position_in_board?(i, j)
        id = :"tile#{(j * BOARD_WIDTH) + i}"
        @sprites[id] = UI::MiningGameTile.new(@theme, @viewport)
        @sprites[id].x = BOARD_POSITION[0] + (UI::MiningGameTile::TILE_SIZE[0] * i)
        @sprites[id].y = BOARD_POSITION[1] + (UI::MiningGameTile::TILE_SIZE[1] * j)
        @sprites[id].z = 20
      end
    end
  end

  #-----------------------------------------------------------------------------

  def themed_filename(filename)
    return filename_with_appendix(filename, "_#{@theme}")
  end

  def background_filename
    return themed_filename(self.class::BACKGROUND_FILENAME)
  end

  # Used as a cursor position offset.
  def index
    return @index
  end

  def position
    return @sprites[:cursor].position.clone
  end

  def hit_count
    return @sprites[:hit_bar].value
  end

  # NOTE: This is what you edit if you want to change the shape of the board to
  #       something other than rectangular.
  def position_in_board?(x, y)
    return x >= 0 && x < BOARD_WIDTH && y >= 0 && y < BOARD_HEIGHT
  end

  #-----------------------------------------------------------------------------

  # hit_type is one of: :normal, :hit_item, :hit_iron
  def hit(wall_damage, damage_pattern, hit_type = :normal)
    @sprites[:cursor].animate(hit_type)
    # Change tile depths
    size = Math.sqrt(damage_pattern.length).floor
    middle_pos = position
    size.times do |j|
      tile_y = middle_pos[1] - (size / 2) + j
      size.times do |i|
        tile_x = middle_pos[0] - (size / 2) + i
        next if !position_in_board?(tile_x, tile_y)
        amt = damage_pattern[(j * size) + i]
        set_tile_depth(tile_x, tile_y, tile_depth(tile_x, tile_y) - amt)
      end
    end
    # Increase crack
    @sprites[:hit_bar].value += wall_damage
    # Play SE
    if hit_type == :hit_iron
      pbSEPlay(:mining_hit_iron)
    else
      case @tool
      when :hammer
        pbSEPlay(:mining_use_hammer)
      else
        pbSEPlay(:mining_use_pick)
      end
    end
    loop do
      Graphics.update
      Input.update
      update
      break if !@sprites[:cursor].animating?
    end
  end

  # Used when the tile hit by a tool exposed part of an item.
  def show_partially_revealed_item
    pbSEPlay(:mining_partial_reveal)
  end

  def show_fully_revealed_items(items)
    return if !items || items.empty?
    @sprites[:cursor].visible = false
    pbSEPlay(:mining_full_reveal)
    # Create flashing sprite containing items
    flashing_sprite = BitmapSprite.new(@sprites[:items].width, @sprites[:items].height, @viewport)
    flashing_sprite.x = @sprites[:items].x
    flashing_sprite.y = @sprites[:items].y
    flashing_sprite.z = @sprites[:items].z + 1
    flashing_sprite.color = Color.new(255, 255, 255, 0)
    place_items(items, flashing_sprite)
    # Animation
    duration = 0.25   # Time in seconds for the whole animation
    timer_start = System.uptime
    loop do
      Graphics.update
      Input.update
      update_visuals
      delta = System.uptime - timer_start
      if delta < duration / 2
        flashing_sprite.color.alpha = lerp(0, 255, duration / 2, delta)
      else
        flashing_sprite.color.alpha = lerp(255, 0, duration / 2, delta - (duration / 2))
      end
      break if delta >= duration
    end
    flashing_sprite.dispose
    @sprites[:cursor].visible = true
  end

  #-----------------------------------------------------------------------------

  def place_items(items, sprite = nil)
    sprite ||= @sprites[:items]
    tile_size = UI::MiningGameTile::TILE_SIZE
    items.each do |item|
      sprite.bitmap.blt(item[1] * tile_size[0],
                        item[2] * tile_size[1],
                        @bitmaps[:"items_#{item[0][1]}"].bitmap,
                        Rect.new(item[0][2] * tile_size[0], item[0][3] * tile_size[1],
                                 item[0][4] * tile_size[0], item[0][5] * tile_size[1]))
    end
  end

  def place_irons(irons)
    tile_size = UI::MiningGameTile::TILE_SIZE
    irons.each do |iron|
      @sprites[:items].bitmap.blt(iron[1] * tile_size[0],
                                  iron[2] * tile_size[1],
                                  @bitmaps[:"irons_#{iron[0][0]}"].bitmap,
                                  Rect.new(iron[0][1] * tile_size[0], iron[0][2] * tile_size[1],
                                           iron[0][3] * tile_size[0], iron[0][4] * tile_size[1]))
    end
  end

  def tile_depth(x, y)
    return @sprites[:"tile#{(y * BOARD_WIDTH) + x}"].layer
  end

  def set_tile_depth(x, y, depth)
    @sprites[:"tile#{(y * BOARD_WIDTH) + x}"]&.layer = depth
  end

  def swap_tool(offset = 1)
    old_index = UI::MiningGame::DAMAGE_PATTERNS.keys.index(@tool)
    new_index = (old_index + offset) % UI::MiningGame::DAMAGE_PATTERNS.keys.length
    @tool = UI::MiningGame::DAMAGE_PATTERNS.keys[new_index]
    @sprites[:cursor].set_tool(@tool)
    refresh_selected_tool
  end

  def refresh_selected_tool
    new_index = UI::MiningGame::DAMAGE_PATTERNS.keys.index(@tool)
    @sprites[:selected_tool].src_rect.x = new_index * 68
    @sprites[:selected_tool].y = 254 - (144 * new_index)
  end

  def win
    @sprites[:cursor].visible = false
    pbWait(0.75)
    pbSEPlay(:mining_revealed_all)
  end

  # Show the wall collapsing.
  def lose
    @sprites[:cursor].visible = false
    pbSEPlay(:mining_end)
    @sprites[:collapse] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    @sprites[:collapse].z = 999
    timer_start = System.uptime
    loop do
      collapse_height = lerp(0, Graphics.height, 0.8, timer_start, System.uptime)
      @sprites[:collapse].bitmap.fill_rect(0, 0, Graphics.width, collapse_height, Color.black)
      Graphics.update
      break if collapse_height == Graphics.height
    end
  end

  #-----------------------------------------------------------------------------

  def refresh_on_index_changed(_old_index = 0)
    pbSEPlay(:mining_cursor)
    old_pos = position
    old_index = (old_pos[1] * BOARD_WIDTH) + old_pos[0]
    @sprites[:cursor].set_position((old_index + @index) % BOARD_WIDTH,
                                   (old_index + @index) / BOARD_WIDTH)
    @index = 0
  end

  #-----------------------------------------------------------------------------

  def update_input
    return nil if @sprites[:cursor].animating?
    # Check for movement to a new option
    @index = 0   # Used as an offset amount rather than a proper value
    if Input.repeat?(Input::UP)
      @index -= BOARD_WIDTH if position_in_board?(position[0], position[1] - 1)
    elsif Input.repeat?(Input::DOWN)
      @index += BOARD_WIDTH if position_in_board?(position[0], position[1] + 1)
    elsif Input.repeat?(Input::LEFT)
      @index -= 1 if position_in_board?(position[0] - 1, position[1])
    elsif Input.repeat?(Input::RIGHT)
      @index += 1 if position_in_board?(position[0] + 1, position[1])
    end
    # Check for interaction
    if Input.trigger?(Input::USE)
      return update_interaction(Input::USE)
    elsif Input.trigger?(Input::BACK)
      return update_interaction(Input::BACK)
    elsif Input.trigger?(Input::ACTION)
      return update_interaction(Input::ACTION)
    end
    return nil
  end

  def update_interaction(input)
    case input
    when Input::USE
      return :hit
    when Input::BACK
      pbPlayCancelSE
      return :quit
    when Input::ACTION
      pbSEPlay(:mining_change_tool)
      swap_tool
    end
  end
end

#===============================================================================
#
#===============================================================================
class UI::MiningGame < UI::BaseScreen
  ACTIONS = HandlerHash.new
  # The tool types that exist and their damage patterns. The pattern must be
  # square and should have a central tile where the tool hits.
  DAMAGE_PATTERNS = {
    :pick   => [0, 1, 0,
                1, 2, 1,
                0, 1, 0],
    :hammer => [1, 2, 1,
                2, 2, 2,
                1, 2, 1]
  }
  # The amount of damage this tool does to the board's health.
  HIT_DAMAGE = {   # Default is 4 if tool doesn't appear in here.
    :pick   => 4,
    :hammer => 8
  }
  BOARD_HEALTH    = 196
  ITEM_COUNT      = [2, 4]   # 2-4 items will be buried
  IRONS_COUNT     = [4, 6]   # 4-6 iron shapes will be buried
  # Whether Spheres can be found. Spheres are very common, and are sold for
  # money at the end of the game.
  INCLUDE_SPHERES = true
  # The names of Sphere and the text color to display their names in.
  SPHERE_NAMES = {
    # Small spheres
    :SMALLREDSPHERE   => [_INTL("Red Sphere"), "FF8C8C,AD6384"],
    :SMALLGREENSPHERE => [_INTL("Green Sphere"), "84FF7B,6BA57B"],
    :SMALLBLUESPHERE  => [_INTL("Blue Sphere"), "73BDFF,637BBD"],
    :SMALLPRISMSPHERE => [_INTL("Prism Sphere"), "FFFFFF,AD9CBD"],
    :SMALLPALESPHERE  => [_INTL("Pale Sphere"), "FFCEF7,AD8CBD"],
    # Large spheres
    :LARGEREDSPHERE   => [_INTL("Red Sphere"), "FF8C8C,AD6384"],
    :LARGEGREENSPHERE => [_INTL("Green Sphere"), "84FF7B,6BA57B"],
    :LARGEBLUESPHERE  => [_INTL("Blue Sphere"), "73BDFF,637BBD"],
    :LARGEPRISMSPHERE => [_INTL("Prism Sphere"), "FFFFFF,AD9CBD"],
    :LARGEPALESPHERE  => [_INTL("Pale Sphere"), "FFCEF7,AD8CBD"],
  }
  # NOTE: Not all items need to be categorised in here.
  ITEM_CATEGORIES = {
    :small_sphere    => [:SMALLREDSPHERE, :SMALLGREENSPHERE, :SMALLBLUESPHERE,
                         :SMALLPRISMSPHERE, :SMALLPALESPHERE],
    :large_sphere    => [:LARGEREDSPHERE, :LARGEGREENSPHERE, :LARGEBLUESPHERE,
                         :LARGEPRISMSPHERE, :LARGEPALESPHERE],
    :sphere          => [:SMALLREDSPHERE, :SMALLGREENSPHERE, :SMALLBLUESPHERE,
                         :SMALLPRISMSPHERE, :SMALLPALESPHERE,
                         :LARGEREDSPHERE, :LARGEGREENSPHERE, :LARGEBLUESPHERE,
                         :LARGEPRISMSPHERE, :LARGEPALESPHERE],
    :rare_sphere     => [:SMALLPRISMSPHERE, :SMALLPALESPHERE,
                         :LARGEPRISMSPHERE, :LARGEPALESPHERE],
    :shard           => [:REDSHARD, :YELLOWSHARD, :BLUESHARD, :GREENSHARD],
    :evolution_stone => [:FIRESTONE, :THUNDERSTONE, :WATERSTONE, :LEAFSTONE,
                         :MOONSTONE, :SUNSTONE, :DUSKSTONE, :DAWNSTONE,
                         :SHINYSTONE, :ICESTONE],
    :fossil          => [:HELIXFOSSIL, :DOMEFOSSIL, :OLDAMBER,
                         :ROOTFOSSIL, :CLAWFOSSIL,
                         :SKULLFOSSIL, :ARMORFOSSIL,
                         :COVERFOSSIL, :PLUMEFOSSIL,
                         :JAWFOSSIL, :SAILFOSSIL,
                         :FOSSILIZEDBIRD, :FOSSILIZEDFISH, :FOSSILIZEDDRAKE, :FOSSILIZEDDINO],
    :plate           => [:FLAMEPLATE, :SPLASHPLATE, :ZAPPLATE, :MEADOWPLATE,
                         :ICICLEPLATE, :FISTPLATE, :TOXICPLATE, :EARTHPLATE,
                         :SKYPLATE, :MINDPLATE, :INSECTPLATE, :STONEPLATE,
                         :SPOOKYPLATE, :DRACOPLATE, :DREADPLATE, :IRONPLATE,
                         :PIXIEPLATE, :BLANKPLATE, :LEGENDPLATE],
    :weather_stone   => [:HEATROCK, :DAMPROCK, :SMOOTHROCK, :ICYROCK]
  }
  # The board can't contain more than 1 item from each of these categories.
  BANNED_DUPLICATE_CATEGORIES  = [:fossil, :plate]
  # The board can contain multiples of any item in these categories.
  ALLOWED_DUPLICATE_CATEGORIES = [:sphere]
  # The board can contain multiples of these items.
  ALLOWED_DUPLICATE_ITEMS      = [:HEARTSCALE]
  # An item has this probability if it doesn't get one from ITEM_PROBABILITIES
  # or ITEM_CATEGORY_PROBABILITIES.
  # A probability is 4 values, only 1 of which is used in any given game:
  #   player's trainer ID is odd
  #   player's trainer ID is even
  #   player's trainer ID is odd and National Dex is unlocked (optional)
  #   player's trainer ID is even and National Dex is unlocked (optional)
  # Alternatively, a probability can just be a single number (not in an array)
  # if you don't want it to vary based on the above criteria.
  DEFAULT_ITEM_PROBABILITY = 10   # Or [10, 10] or [10, 10, 10, 10]
  # Each item in these categories gets the associated probability, unless the
  # item has its own probability in ITEM_PROBABILITIES.
  ITEM_CATEGORY_PROBABILITIES = {
    :shard => [13, 13, 17, 17],
    :plate => [1, 1, 1, 1]
  }
  # If an item is listed in here, it has the given probability instead of a
  # category's probability or the default probability.
  ITEM_PROBABILITIES = {
    # Small Spheres
    :SMALLREDSPHERE   => [167, 194, 110, 164],
    :SMALLGREENSPHERE => [150, 150, 107, 107],
    :SMALLBLUESPHERE  => [194, 167, 150, 124],
    :SMALLPRISMSPHERE => [30, 33, 27, 20],
    :SMALLPALESPHERE  => [22, 30, 20, 27],
    # Large Spheres
    :LARGEREDSPHERE   => [83, 96, 61, 75],
    :LARGEGREENSPHERE => [75, 75, 53, 53],
    :LARGEBLUESPHERE  => [96, 83, 75, 61],
    :LARGEPRISMSPHERE => [15, 13, 13, 10],
    :LARGEPALESPHERE  => [13, 15, 10, 13],
    # Evolution stones
    :FIRESTONE        => [4, 1, 30, 5],
    :THUNDERSTONE     => [4, 1, 30, 5],
    :WATERSTONE       => [1, 4, 5, 30],
    :LEAFSTONE        => [2, 4, 5, 30],
    :MOONSTONE        => [2, 4, 3, 15],
    :SUNSTONE         => [4, 1, 15, 3],
    # Fossils
    :HELIXFOSSIL      => [0, 0, 12, 4],
    :DOMEFOSSIL       => [0, 0, 1, 13],
    :OLDAMBER         => [0, 0, 5, 5],
    :ROOTFOSSIL       => [0, 0, 4, 12],
    :CLAWFOSSIL       => [0, 0, 12, 4],
    :SKULLFOSSIL      => [25, 0, 12, 0],
    :ARMORFOSSIL      => [0, 25, 0, 12],
    # Weather stones
    :HEATROCK         => [2, 1, 11, 5],
    :DAMPROCK         => [1, 2, 5, 11],
    :SMOOTHROCK       => [1, 2, 5, 11],
    :ICYROCK          => [2, 1, 11, 5],
    # Other
    :EVERSTONE        => [4, 4, 20, 20],
    :HARDSTONE        => [4, 4, 20, 20],
    :HEARTSCALE       => [33, 33, 30, 30],
    :IRONBALL         => [1, 1, 2, 5],
    :LIGHTCLAY        => [1, 1, 5, 2],
    :MAXREVIVE        => [1, 1, 2, 2],
    :ODDKEYSTONE      => [0, 0, 2, 2],
    :OVALSTONE        => [0, 0, 0, 0],   # NOTE: This one is unobtainable.
    :RAREBONE         => [2, 2, 10, 10],
    :REVIVE           => [8, 8, 10, 10],
    :STARPIECE        => [2, 2, 10, 10],
  }

  def initialize(theme = nil)
    @theme = theme
    super()
    @items = []
    @irons = []
    distribute_items
    distribute_irons
    bury_board
  end

  def initialize_visuals
    @visuals = UI::MiningGameVisuals.new(@theme)
  end

  #-----------------------------------------------------------------------------

  def hit_count
    return @visuals.hit_count
  end

  def tool
    return @visuals.tool
  end

  # Returns what is buried at the given coordinates.
  def thing_at_position(x, y)
    ret = nil
    [@items, @irons].each_with_index do |group, i|
      group.each do |item|
        next if item[1] + item[0][4 - i] <= x
        next if item[2] + item[0][5 - i] <= y
        next if x < item[1]
        next if y < item[2]
        existing_pattern = item[0][6 - i]
        existing_pattern.length.times do |j|
          next if existing_pattern[j] == 0
          this_x = item[1] + (j % item[0][4 - i])
          this_y = item[2] + (j / item[0][4 - i])
          next if this_x != x || this_y != y
          ret = [(i == 0) ? :item : :iron, item]
          break
        end
        break if ret
      end
      break if ret
    end
    return ret || [:none]
  end

  # Returns whether new_item (which can be an item or an iron) overlaps with any
  # item/iron already on the board.
  def item_overlaps?(item_type, new_item, new_item_x, new_item_y)
    new_array_offset = (item_type == :iron) ? 1 : 0
    new_item_width = new_item[4 - new_array_offset]
    new_item_height = new_item[5 - new_array_offset]
    new_pattern = new_item[6 - new_array_offset]
    ret = false
    [@items, @irons].each_with_index do |group, offset|
      group.each do |item|
        # Check coordinates
        next if item[1] + item[0][4 - offset] <= new_item_x    # Existing item fully to left of new item
        next if item[2] + item[0][5 - offset] <= new_item_y    # Existing item fully above new item
        next if new_item_x + new_item_width <= item[1]         # Existing item fully to right of new item
        next if new_item_y + new_item_height <= item[2]        # Existing item fully below new item
        # Check patterns
        existing_pattern = item[0][6 - offset]
        existing_pattern.length.times do |i|
          next if existing_pattern[i] == 0   # Not occupied by existing item
          existing_x = item[1] + (i % item[0][4 - offset])
          existing_y = item[2] + (i / item[0][4 - offset])
          new_pattern.length.times do |j|
            next if new_pattern[j] == 0   # Not occupied by new item
            new_x = new_item_x + (j % new_item_width)
            new_y = new_item_y + (j / new_item_width)
            ret = (new_x == existing_x && new_y == existing_y)
            break if ret
          end
          break if ret
        end
        break if ret
      end
      break if ret
    end
    return ret
  end

  # Returns all items that are fully exposed but which haven't been marked as
  # revealed, i.e. they have just been dug up and are about to flash white.
  def fully_revealed_items
    ret = []
    @items.each do |item|
      next if item[3]   # Already fully revealed
      fully_revealed = true
      item[0][6].length.times do |j|
        next if item[0][6][j] == 0
        x = item[1] + (j % item[0][4])
        y = item[2] + (j / item[0][4])
        next if @visuals.tile_depth(x, y) == 0   # Exposed
        fully_revealed = false
        break
      end
      ret.push(item) if fully_revealed
    end
    return ret
  end

  #-----------------------------------------------------------------------------

  # This is the desired number of items to bury. If RNG is unbelievably unlucky,
  # the board may have fewer items than this.
  def item_count
    return rand(*ITEM_COUNT)
  end

  # Returns all items that could be buried.
  # NOTE: If you want the item pool to vary during your game, edit this method.
  def possible_items
    ret = []
    UI::MiningGameVisuals::ITEMS.each do |item|
      ret.push([item[0]]) if ret.none? { |itm| itm[0] == item[0] }
    end
    if !INCLUDE_SPHERES
      ret.delete_if { |item| ITEM_CATEGORIES[:sphere].include?(item[0]) }
    end
    return ret
  end

  # Returns the relative probability of item appearing on the board.
  # NOTE: If you want to change how item probabilities are determined (i.e.
  #       based on something other than/as well as the player's trainer ID being
  #       odd/even and whether the National Dex is unlocked), edit this method.
  def probability_of_item(item)
    # Get the set of probabilities for the item
    values = DEFAULT_ITEM_PROBABILITY
    group = nil
    ITEM_CATEGORIES.each_pair do |grp, items|
      next if !items.include?(item)
      group = grp
      break
    end
    values = ITEM_CATEGORY_PROBABILITIES[group] if group && ITEM_CATEGORY_PROBABILITIES[group]
    values = ITEM_PROBABILITIES[item] if ITEM_PROBABILITIES[item]
    # Get the one probability value we want
    return values if !values.is_a?(Array)
    index = ($player&.id&.even?) ? 1 : 0
    index += 2 if $player&.pokedex&.unlocked?(-1) && values[index + 2]
    return values[index]
  end

  # Returns an array of [item, probability] that could appear on the board. You
  # shouldn't need to change this method, but you can if you want.
  def possible_items_with_probabilities
    ret = possible_items
    ret.each { |item| item[1] = probability_of_item(item[0]) }
    ret.delete_if { |item| item[1] == 0 }
    return ret
  end

  # Returns all variants of this_item, i.e. different rotations of it. One of
  # these variants is chosen at random to be placed on the board. You shouldn't
  # need to change this method.
  def item_variants(this_item)
    ret = []
    UI::MiningGameVisuals::ITEMS.each do |item|
      ret.push(item) if item[0] == this_item
    end
    return ret
  end

  # Returns all the iron shapes. You shouldn't need to change this method.
  def possible_irons
    return UI::MiningGameVisuals::IRONS
  end

  #-----------------------------------------------------------------------------

  # Decides which items are put on the board. You probably won't need to change
  # this method; look at the methods above and some of this class's constants if
  # you want to fiddle with the item count/item pool/probabilities.
  def distribute_items
    item_pool = possible_items_with_probabilities
    item_count.times do
      500.times do   # Try 500 times to add an item
        item = item_pool.weighted_sample(1, 1)   # 1 sample, weight in index 1
        variants = item_variants(item)
        next if variants.empty?
        variant = variants.sample
        item_x = rand(UI::MiningGameVisuals::BOARD_WIDTH - variant[4] + 1)
        item_y = rand(UI::MiningGameVisuals::BOARD_HEIGHT - variant[5] + 1)
        in_board = true
        variant[6].each_with_index do |pattern, i|
          next if pattern == 0
          next if @visuals.position_in_board?(item_x + (i % variant[4]), item_y + (i / variant[4]))
          in_board = false
          break
        end
        next if !in_board
        next if item_overlaps?(:item, variant, item_x, item_y)
        @items.push([variant, item_x, item_y])
        # Remove all other items from the pool if they're in the same category
        # (for certain categories only)
        BANNED_DUPLICATE_CATEGORIES.each do |category|
          next if !ITEM_CATEGORIES[category]&.include?(variant[0])
          item_pool.delete_if { |itm| ITEM_CATEGORIES[category].include?(itm[0]) }
        end
        # Remove the item from the pool (no duplicate items)
        duplicates_allowed = false
        ALLOWED_DUPLICATE_CATEGORIES.each do |category|
          next if !ITEM_CATEGORIES[category]&.include?(variant[0])
          duplicates_allowed = true
        end
        duplicates_allowed = true if ALLOWED_DUPLICATE_ITEMS.include?(variant[0])
        if !duplicates_allowed
          item_pool.delete_if { |itm| itm[0] == variant[0] }
        end
        break
      end
    end
    @visuals.place_items(@items)
  end

  # Decides which iron shapes are put on the board.
  def distribute_irons
    iron_pool = possible_irons
    iron_count = rand(*IRONS_COUNT)
    iron_count.times do
      500.times do   # Try 500 times to add an iron
        iron = iron_pool.sample
        iron_x = rand(UI::MiningGameVisuals::BOARD_WIDTH - iron[3] + 1)
        iron_y = rand(UI::MiningGameVisuals::BOARD_HEIGHT - iron[4] + 1)
        in_board = true
        iron[5].each_with_index do |pattern, i|
          next if pattern == 0
          next if @visuals.position_in_board?(iron_x + (i % iron[3]), iron_y + (i / iron[3]))
          in_board = false
          break
        end
        next if !in_board
        next if item_overlaps?(:iron, iron, iron_x, iron_y)
        @irons.push([iron, iron_x, iron_y])
        break
      end
    end
    @visuals.place_irons(@irons)
  end

  def bury_board
    board_width = UI::MiningGameVisuals::BOARD_WIDTH
    board_height = UI::MiningGameVisuals::BOARD_HEIGHT
    middle_layer_pattern = [0, 0, 4, 4, 4, 4, 0, 0,
                            0, 4, 4, 4, 4, 4, 4, 0,
                            4, 4, 4, 4, 4, 4, 0, 0,
                            4, 4, 4, 4, 4, 4, 0, 0,
                            4, 4, 4, 4, 4, 4, 0, 0,
                            4, 4, 4, 4, 4, 4, 0, 0,
                            0, 4, 4, 4, 4, 4, 4, 0,
                            0, 0, 4, 4, 4, 4, 0, 0]
     middle_layer_pattern_width = 8
     middle_layer_pattern_height = middle_layer_pattern.length / middle_layer_pattern_width
     middle_layer_tries = 10
     top_layer_pattern = [0, 6, 6, 6, 0,
                          6, 6, 6, 6, 6,
                          6, 6, 6, 6, 6,
                          6, 6, 6, 6, 6,
                          0, 6, 6, 6, 0]
     top_layer_pattern_width = 5
     top_layer_pattern_height = top_layer_pattern.length / top_layer_pattern_width
     top_layer_tries = 15
    # Calculate depths
    depths = []
    board_width.times { |x| depths[x] = [2] * board_height }   # Default 2 everywhere
    # Middle layer
    middle_layer_tries.times do
      x = rand(1 - middle_layer_pattern_width, UI::MiningGameVisuals::BOARD_WIDTH - 1)
      y = rand(1 - middle_layer_pattern_height, UI::MiningGameVisuals::BOARD_HEIGHT - 1)
      middle_layer_pattern.each_with_index do |new_depth, i|
        next if new_depth == 0
        next if !@visuals.position_in_board?(x + (i % middle_layer_pattern_width), y + (i / middle_layer_pattern_width))
        depths[x + (i % middle_layer_pattern_width)][y + (i / middle_layer_pattern_width)] = new_depth
      end
    end
    # Top layer (blobs can only be placed wholly on middle layer)
    top_layer_tries.times do
      x = rand(1 - top_layer_pattern_width, UI::MiningGameVisuals::BOARD_WIDTH - 1)
      y = rand(1 - top_layer_pattern_height, UI::MiningGameVisuals::BOARD_HEIGHT - 1)
      can_place_here = true
      top_layer_pattern.each_with_index do |new_depth, i|
        next if !@visuals.position_in_board?(x + (i % top_layer_pattern_width), y + (i / top_layer_pattern_width))
        next if depths[x + (i % top_layer_pattern_width)][y + (i / top_layer_pattern_width)] == 4
        can_place_here = false
        break
      end
      next if !can_place_here
      top_layer_pattern.each_with_index do |new_depth, i|
        next if new_depth == 0
        next if !@visuals.position_in_board?(x + (i % top_layer_pattern_width), y + (i / top_layer_pattern_width))
        depths[x + (i % top_layer_pattern_width)][y + (i / top_layer_pattern_width)] = new_depth
      end
    end
    # Apply depths
    board_width.times do |x|
      board_height.times do |y|
        @visuals.set_tile_depth(x, y, depths[x][y]) if @visuals.position_in_board?(x, y)
      end
    end
  end

  #-----------------------------------------------------------------------------

  ACTIONS.add(:hit, {
    :effect => proc { |screen|
      screen.hit
      next nil
    }
  })

  def hit
    wall_damage = HIT_DAMAGE[tool] || 4
    wall_damage = 0 if $DEBUG && Input.press?(Input::CTRL)
    damage_pattern = DAMAGE_PATTERNS[tool] || DAMAGE_PATTERNS[:pick]
    hit_type = :normal   # Or :hit_item or :hit_iron
    if @visuals.tile_depth(*@visuals.position) <= damage_pattern[damage_pattern.length / 2]
      case thing_at_position(*@visuals.position)[0]
      when :iron
        hit_type = :hit_iron
        damage_pattern = [damage_pattern[damage_pattern.length / 2]]
      when :item
        hit_type = :hit_item
      end
    end
    @visuals.hit(wall_damage, damage_pattern, hit_type)
    revealed_items = fully_revealed_items
    if !revealed_items.empty?
      @visuals.show_fully_revealed_items(revealed_items)
      revealed_items.each { |item| item[3] = true }   # Mark as fully revealed
    elsif hit_type == :hit_item
      @visuals.show_partially_revealed_item
    end
  end

  #-----------------------------------------------------------------------------

  # Triggers at end of game.
  def payout
    @items.each do |item|
      payout_item(item[0][0]) if item[3]   # Fully revealed
    end
  end

  def payout_item(item)
    if GameData::Item.exists?(item)
      # Item
      if $bag.add(item)
        show_message(_INTL("One {1} was obtained.", GameData::Item.get(item).name))
      else
        show_message(_INTL("One {1} was found, but you have no room for it.",
                           GameData::Item.get(item).name))
      end
    else
      # Sphere
      # NOTE: Essentials doesn't support Spheres by default, so any that you dig
      #       up are turned into money. If you're adding Spheres as items or
      #       pseudo-items, here is where you should edit to give Spheres to the
      #       player instead of money.
      size = sphere_size(item)
      if $player&.money < Settings::MAX_MONEY
        price = size * 10
        price = size * 20 if ITEM_CATEGORIES[:rare_sphere].include?(item)
        $player.money += price
        show_message(_INTL("You obtained a {1}, size {2}!\nYou earned ${3} for it.", sphere_name(item), size, price))
      else
        show_message(_INTL("You obtained a {1}, size {2}!", sphere_name(item), size))
      end
    end
  end

  def sphere_name(item, colored = true)
    ret = SPHERE_NAMES[item]
    return "<c3=#{ret[1]}>#{_INTL(ret[0])}</c3>" if ret && colored
    return (ret) ? _INTL(ret[0]) : _INTL("Strange Sphere")
  end

  def sphere_size(item)
    ret = 1
    ret += rand(4) if !ITEM_CATEGORIES[:rare_sphere].include?(item)   # Not Prism/Pale
    ret += 10 if ITEM_CATEGORIES[:large_sphere].include?(item)
    if hit_count <= BOARD_HEALTH
      ret += 5   # Wall didn't collapse
      ret += (BOARD_HEALTH - hit_count) / (BOARD_HEALTH / 5)
    end
    return ret
  end

  #-----------------------------------------------------------------------------

  def main
    start_screen
    if $DEBUG
      divider_length = _INTL("Mining Game").length
      echoln ""
      echoln "=" * divider_length
      echoln _INTL("Mining Game")
      echoln "=" * divider_length
      echoln _INTL("While hitting, hold Ctrl to prevent the crack growing.")
      echoln "=" * divider_length
      debug_echo_board
      echoln "=" * divider_length
    end
    pbSEPlay(:mining_start)
    show_message(_INTL("Something pinged in the wall!\n{1} confirmed!", @items.length))
    loop do
      break if on_start_main_loop
      command = @visuals.navigate
      if command == :quit
        break if show_confirm_message(_INTL("Are you sure you want to give up?"))
      end
      command = perform_action(command)
      break if command == :quit
      break if @disposed
    end
    payout
    end_screen
    echoln "" if $DEBUG
  end

  def debug_echo_board
    board_width = UI::MiningGameVisuals::BOARD_WIDTH
    echoing = []
    item_key = {:iron => "#"}
    @items.each do |item|
      if !item_key[item[0][0]]
        item_key[item[0][0]] = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"][item_key.length - 1] || "?"
      end
      item[0][6].each_with_index do |occupied, i|
        next if occupied == 0
        x = item[1] + (i % item[0][4])
        y = item[2] + (i / item[0][4])
        echoing[(y * board_width) + x] = item_key[item[0][0]]
      end
    end
    @irons.each do |item|
      item[0][5].each_with_index do |occupied, i|
        next if occupied == 0
        x = item[1] + (i % item[0][3])
        y = item[2] + (i / item[0][3])
        echoing[(y * board_width) + x] = item_key[:iron]
      end
    end
    (board_width * UI::MiningGameVisuals::BOARD_HEIGHT).times do |i|
      echoln "" if i > 0 && (i % board_width == 0)
      if echoing[i] == item_key[:iron]
        echo Console.markup_style(echoing[i], text: :light_gray)
      elsif echoing[i]
        echo Console.markup_style(echoing[i], text: :green)
      elsif @visuals.position_in_board?(i % board_width, i / board_width)
        echo Console.markup_style(".", text: :dark_gray)
      else
        echo " "
      end
      echo " "
    end
    echoln ""
    item_key.each_pair do |item, letter|
      if item == :iron
        item_name = _INTL("Iron")
      else
        item_name = (GameData::Item.exists?(item)) ? GameData::Item.get(item).name : sphere_name(item, false)
      end
      text_color = (item == :iron) ? :dark_gray : :green
      echoln Console.markup_style(letter, text: text_color) + " = #{item_name}"
    end
  end

  def on_start_main_loop
    # Check for all items revealed
    found_all = true
    @items.each do |i|
      found_all = false if !i[3]
      break if !found_all
    end
    if found_all
      @visuals.win
      show_message(_INTL("Everything was dug up!"))
      return true
    end
    # Check for end of game
    if hit_count > BOARD_HEALTH
      @visuals.lose
      show_message(_INTL("The wall collapsed!"))
      return true
    end
    return false
  end
end

#===============================================================================
#
#===============================================================================
def pbMiningGame(theme = nil)
  pbFadeOutIn { UI::MiningGame.new(theme).main }
end
