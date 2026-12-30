module Debug
  DEBUG_SETTINGS_FILE_PATH = if File.directory?(System.data_directory)
                               System.data_directory + "debug_settings.rxdata"
                             else
                               "./debug_settings.rxdata"
                             end
  MAP_ZOOM_FACTORS = [1, 2, 4]

  def self.load_settings
    ret = {}
    ret = SaveData.get_data_from_file(DEBUG_SETTINGS_FILE_PATH) if File.file?(DEBUG_SETTINGS_FILE_PATH)
    ret[:color_scheme]    ||= :light
    ret[:map_zoom_factor] ||= 1
    return ret
  end

  def self.save_settings(settings)
    File.open(DEBUG_SETTINGS_FILE_PATH, "wb") { |file| Marshal.dump(settings, file) }
  end

  #=============================================================================

  def self.weathers_to_hash(include_none = false)
    ret = []
    GameData::Weather.each { |itm| ret.push([itm.id, itm.name]) if itm.id != :None }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:None, "---"]) if include_none
    return ret.to_h
  end

  def self.environments_to_hash(include_none = false)
    ret = []
    GameData::Environment.each { |itm| ret.push([itm.id, itm.name]) if itm.id != :None }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:None, "---"]) if include_none
    return ret.to_h
  end

  def self.targets_to_hash(include_none = false)
    ret = []
    GameData::Target.each { |itm| ret.push([itm.id, itm.name]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  def self.regions_to_hash(include_none = false)
    ret = []
    GameData::TownMap.each { |itm| ret.push([itm.id, sprintf("[%d] %s", itm.id, itm.name)]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([-1, "---"]) if include_none
    return ret.to_h
  end

  def self.types_to_hash(include_none = false)
    ret = []
    GameData::Type.each { |itm| ret.push([itm.id, itm.name]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  def self.abilities_to_hash(include_none = false)
    ret = []
    GameData::Ability.each { |itm| ret.push([itm.id, itm.name]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  def self.moves_to_hash(include_none = false)
    ret = []
    GameData::Move.each { |itm| ret.push([itm.id, itm.name]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  def self.move_function_codes
    codes = Battle::Move.descendants
    codes.map! { |code| (code.name + "").gsub!("Battle::Move::", "") }
    codes.sort!
    ["None", "Unimplemented", "Confusion", "Struggle", "StatUpMove",
     "MultiStatUpMove", "StatDownMove", "TargetStatDownMove",
     "TargetMultiStatDownMove", "FixedDamageMove", "TwoTurnMove", "HealingMove",
     "RecoilMove", "ProtectMove", "WeatherMove", "TerrainMove", "PledgeMove"].each do |code|
      codes.delete(code)
    end
    codes.prepend("None")
    codes.push("Unimplemented")
    return codes
  end

  def self.items_to_hash(include_none = false)
    ret = []
    GameData::Item.each { |itm| ret.push([itm.id, itm.name]) }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  def self.poke_balls_to_hash(include_none = false)
    ret = []
    GameData::Item.each { |itm| ret.push([itm.id, itm.name]) if itm.is_poke_ball? }
    ret.sort! { |a, b| a[1] <=> b[1] }
    ret.prepend([:NONE, "---"]) if include_none
    return ret.to_h
  end

  #=============================================================================

  def self.map_name(map_id = 0)
    return "---" if !map_id || map_id == 0
    map_infos = pbLoadMapInfos
    map_name = map_infos[map_id]&.name || "???"
    return sprintf("%03d: %s", map_id, map_name)
  end

  def self.map_name_and_coordinates(map_id = 0, map_x = 0, map_y = 0)
    return "---" if !map_id || map_id == 0
    map_infos = pbLoadMapInfos
    map_name = map_infos[map_id]&.name || "???"
    return sprintf("%03d: %s (%d,%d)", map_id, map_name, map_x, map_y)
  end

  def self.town_map_position_and_size(region_id = -1, region_x = 0, region_y = 0, width = 1, pattern = "1")
    return "---" if region_id < 0
    region_data = GameData::TownMap.try_get(region_id)
    region_name = (region_data) ? region_data.name : "???"
    return sprintf("%d: %s (at %d,%d)", region_id, region_name, region_x, region_y)
  end
end

#===============================================================================
#
#===============================================================================
class Debug::EditorBase
  GAME_DATA = nil
  COMMON_FLAGS = []

  CONTAINER_BORDER    = 3
  WINDOW_WIDTH        = 1200
  WINDOW_HEIGHT       = [900, Graphics.display_height - 100].min   # 100 is ~ height of window title bar and taskbar
  LIST_BORDER_PADDING = UIControls::List::LIST_FRAME_THICKNESS * 2
  # NOTE: The innermost ring of pixels drawn around an area are the same color
  #       as it, making it look 1 pixel wider in each direction than it actually
  #       is. EDGE_BUFFER compensates for this.
  EDGE_BUFFER         = 1
  ELEMENT_SPACING     = 2
  EDGE_SPACING        = ELEMENT_SPACING - EDGE_BUFFER
  HEADER_HEIGHT       = 32
  HEADER_OFFSET_X     = 0   # Position of headers relative to what they're labelling
  HEADER_OFFSET_Y     = 3
  ROW_HEIGHT          = 24

  NAME_TEXT_BOX_WIDTH      = 192
  HALF_NAME_TEXT_BOX_WIDTH = (NAME_TEXT_BOX_WIDTH - (ELEMENT_SPACING * 2)) / 2
  MESSAGE_BUTTON_WIDTH     = 150
  MESSAGE_BUTTON_HEIGHT    = 32
  BIG_BUTTON_WIDTH         = 150
  BIG_BUTTON_HEIGHT        = 32
  MEDIUM_BUTTON_WIDTH      = 96
  MEDIUM_BUTTON_HEIGHT     = 26
  INLINE_BUTTON_WIDTH      = 50   # For small buttons next to text
  INLINE_BUTTON_HEIGHT     = 20

  SCROLLBAR_THICKNESS = UIControls::Scrollbar::SLIDER_WIDTH
  LIST_HEIGHT_PADDING = (EDGE_BUFFER + 1) * 2   # For gap and border at top and bottom of list control
  FLAGS_BOX_WIDTH     = 220

  MENU_BAR_BUTTON_X           = EDGE_SPACING
  MENU_BAR_BUTTON_Y           = EDGE_SPACING
  MENU_BAR_BUTTON_WIDTH       = 74   # Same as AnimationEditor::MenuBar::BUTTON_WIDTH
  MENU_BAR_BUTTON_HEIGHT      = 26   # Same as AnimationEditor::MenuBar::BUTTON_HEIGHT
  MENU_BAR_X                  = 0
  MENU_BAR_Y                  = 0
  MENU_BAR_WIDTH              = WINDOW_WIDTH
  MENU_BAR_HEIGHT             = MENU_BAR_BUTTON_HEIGHT + ((CONTAINER_BORDER + EDGE_SPACING) * 2)   # 28
  COLOR_SCHEME_CONTROL_WIDTH  = 100
  COLOR_SCHEME_CONTROL_HEIGHT = UIControls::ListedContainer::LINE_SPACING
  COLOR_SCHEME_CONTROL_X      = MENU_BAR_WIDTH - (CONTAINER_BORDER * 2) - COLOR_SCHEME_CONTROL_WIDTH - EDGE_SPACING - 3
  COLOR_SCHEME_CONTROL_Y      = (MENU_BAR_HEIGHT - (CONTAINER_BORDER * 2) - COLOR_SCHEME_CONTROL_HEIGHT) / 2
  COLOR_SCHEME_LABEL_X        = COLOR_SCHEME_CONTROL_X - 105

  ITEM_LIST_CONTAINER_X       = 0
  ITEM_LIST_CONTAINER_Y       = MENU_BAR_Y + MENU_BAR_HEIGHT
  ITEM_LIST_CONTAINER_WIDTH   = 240
  ITEM_LIST_CONTAINER_HEIGHT  = -1   # All remaining height
  PROPERTIES_CONTAINER_X      = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH
  PROPERTIES_CONTAINER_Y      = ITEM_LIST_CONTAINER_Y
  PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height
  ITEM_LIST_ROWS              = [30, (WINDOW_HEIGHT - MENU_BAR_HEIGHT - HEADER_HEIGHT - 90) / UIControls::List::ROW_HEIGHT].min

  # Pop-up window
  MESSAGE_BOX_WIDTH   = WINDOW_WIDTH * 3 / 4
  MESSAGE_BOX_HEIGHT  = 160
  MESSAGE_BOX_SPACING = 16

  GRAPHIC_CHOOSER_PREVIEW_SIZE     = [480, 320]
  GRAPHIC_CHOOSER_PREVIEW_BORDER   = 2
  GRAPHIC_CHOOSER_FILE_LIST_X      = EDGE_SPACING
  GRAPHIC_CHOOSER_FILE_LIST_Y      = HEADER_HEIGHT
  GRAPHIC_CHOOSER_FILE_LIST_WIDTH  = (BIG_BUTTON_WIDTH * 2) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  GRAPHIC_CHOOSER_FILE_LIST_HEIGHT = (ROW_HEIGHT * 15) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  GRAPHIC_CHOOSER_WINDOW_WIDTH     = GRAPHIC_CHOOSER_FILE_LIST_X + GRAPHIC_CHOOSER_FILE_LIST_WIDTH + (ELEMENT_SPACING + (GRAPHIC_CHOOSER_PREVIEW_BORDER * 2)) + GRAPHIC_CHOOSER_PREVIEW_SIZE[0] + EDGE_SPACING
  GRAPHIC_CHOOSER_WINDOW_HEIGHT    = GRAPHIC_CHOOSER_FILE_LIST_Y + GRAPHIC_CHOOSER_FILE_LIST_HEIGHT + ELEMENT_SPACING + 20 + EDGE_SPACING

  AUDIO_CHOOSER_FILE_LIST_X      = EDGE_SPACING
  AUDIO_CHOOSER_FILE_LIST_Y      = HEADER_HEIGHT
  AUDIO_CHOOSER_FILE_LIST_WIDTH  = (BIG_BUTTON_WIDTH * 2) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  AUDIO_CHOOSER_FILE_LIST_HEIGHT = (ROW_HEIGHT * 15) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  AUDIO_CHOOSER_WINDOW_WIDTH     = AUDIO_CHOOSER_FILE_LIST_X + AUDIO_CHOOSER_FILE_LIST_WIDTH + ELEMENT_SPACING + BIG_BUTTON_WIDTH + EDGE_SPACING
  AUDIO_CHOOSER_WINDOW_HEIGHT    = AUDIO_CHOOSER_FILE_LIST_Y + AUDIO_CHOOSER_FILE_LIST_HEIGHT + ELEMENT_SPACING + 20 + EDGE_SPACING

  LOCATION_CHOOSER_VIEWPORT_SIZE   = [512, 384]
  LOCATION_CHOOSER_PREVIEW_BORDER  = 2
  LOCATION_CHOOSER_MAP_LIST_X      = EDGE_SPACING
  LOCATION_CHOOSER_MAP_LIST_Y      = HEADER_HEIGHT
  LOCATION_CHOOSER_MAP_LIST_WIDTH  = (BIG_BUTTON_WIDTH * 2) + (UIControls::List::LIST_FRAME_THICKNESS * 2) + 3
  LOCATION_CHOOSER_MAP_LIST_HEIGHT = (ROW_HEIGHT * 20) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  LOCATION_CHOOSER_WINDOW_WIDTH    = LOCATION_CHOOSER_MAP_LIST_X + LOCATION_CHOOSER_MAP_LIST_WIDTH + (ELEMENT_SPACING + (LOCATION_CHOOSER_PREVIEW_BORDER * 2)) + LOCATION_CHOOSER_VIEWPORT_SIZE[0] + SCROLLBAR_THICKNESS + EDGE_SPACING + 3
  LOCATION_CHOOSER_WINDOW_HEIGHT   = LOCATION_CHOOSER_MAP_LIST_Y + LOCATION_CHOOSER_MAP_LIST_HEIGHT + ELEMENT_SPACING + 20 + EDGE_SPACING

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  #       That thickness is deducted from the values as appropriate when
  #       creating the containers.
  BASE_CONTAINER_AREAS = {
    :menu_bar => [0, 0, WINDOW_WIDTH, MENU_BAR_BUTTON_HEIGHT + ((CONTAINER_BORDER + EDGE_SPACING) * 2)]
  }
  CONTAINER_AREAS = {   # Can be replaced by child classes
    :item_list => [ITEM_LIST_CONTAINER_X, ITEM_LIST_CONTAINER_Y, ITEM_LIST_CONTAINER_WIDTH, ITEM_LIST_CONTAINER_HEIGHT]
  }
  SCROLLABLE_CONTAINER_AREAS = {   # Can be replaced by child classes
    :properties => [PROPERTIES_CONTAINER_X, PROPERTIES_CONTAINER_Y, PROPERTIES_CONTAINER_WIDTH, PROPERTIES_CONTAINER_HEIGHT]
  }
  CONTAINER_LABEL_WIDTHS = {
    :properties => 135,
  }

  GRAPHICS_FILE_TYPES = [".png", ".jpg", ".jpeg"]
  AUDIO_FILE_TYPES = [".wav", ".ogg", ".mp3", ".midi", ".mid", ".wma"]
  BGM_FOLDER = "Audio/BGM/"
  ME_FOLDER = "Audio/ME/"

  include UIControls::StyleMixin

  def initialize
    @viewports = []
    @bitmaps = {}
    @sprites = {}
    @settings = Debug.load_settings
    @filter = ""
    @quit = false
    initialize_parameters
    initialize_viewports
    initialize_bitmaps
    initialize_overlay
    initialize_sprites
    initialize_control_containers
    initialize_controls
    initialize_values
    initialize_background
    self.color_scheme = @settings[:color_scheme]
    refresh
  end

  def initialize_parameters
    load_game_data
    @item_id = @data.keys.first || 0
    @item = @data[@item_id]   # An instance of GameData::Whatever
    # TODO: Clear @sub_item and @sub_item_id.
    calculate_local_flags_from_data
  end

  def initialize_viewports
    @viewport = Viewport.new(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT)
    @viewport.z = 99_999 + ((@data) ? 100 : 0)
    @viewports.push(@viewport)
    @pop_up_viewport = Viewport.new(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT)
    @pop_up_viewport.z = @viewport.z + 50
    @viewports.push(@pop_up_viewport)
  end

  def initialize_bitmaps; end

  def initialize_background
    # Background
    @sprites[:background] = BitmapSprite.new(WINDOW_WIDTH, WINDOW_HEIGHT, @viewport)
    @sprites[:background].z = -1000
    # Semi-transparent black overlay to dim the screen while a pop-up window is open
    @sprites[:pop_up_background] = BitmapSprite.new(WINDOW_WIDTH, WINDOW_HEIGHT, @pop_up_viewport)
    @sprites[:pop_up_background].z = -100
    @sprites[:pop_up_background].visible = false
    # Draw in these sprites
    draw_background
    draw_popup_background
  end

  def initialize_overlay; end

  def initialize_sprites; end

  def initialize_control_containers
    category_headers = headers
    header_height = UIControls::ListedContainer::HEADER_HEIGHT
    @containers = {}
    [BASE_CONTAINER_AREAS,
     self.class::CONTAINER_AREAS,
     self.class::SCROLLABLE_CONTAINER_AREAS].each do |areas|
      next if areas.nil?
      areas.each_pair do |key, area|
        # Calculate the size of the container (area includes CONTAINER_BORDER
        # all round)
        new_area = [area[0] + CONTAINER_BORDER, area[1] + CONTAINER_BORDER,
                    area[2] - (CONTAINER_BORDER * 2), area[3] - (CONTAINER_BORDER * 2)]
        new_area[2] = WINDOW_WIDTH - new_area[0] - CONTAINER_BORDER if area[2] < 0
        new_area[3] = WINDOW_HEIGHT - new_area[1] - CONTAINER_BORDER if area[3] < 0
        # Create a header container and add the header text to it, if relevant
        if category_headers[key]
          @containers[:"#{key}_header"] = UIControls::ListedContainer.new(
            new_area[0], new_area[1] + HEADER_OFFSET_Y, new_area[2], header_height, @viewport
          )
          @containers[:"#{key}_header"].add_header_label(:"#{key}_header_label", category_headers[key])
          new_area[1] += header_height
          new_area[3] -= header_height
        end
        # Make the container
        if areas == self.class::SCROLLABLE_CONTAINER_AREAS
          @containers[key] = UIControls::ScrollableListedContainer.new(*new_area, @viewport)
        else
          @containers[key] = UIControls::ViewportedListedContainer.new(*new_area, @viewport)
        end
        # Set the width of the label column in the container
        if self.class.const_defined?(:CONTAINER_LABEL_WIDTHS) && self.class::CONTAINER_LABEL_WIDTHS[key]
          @containers[key].label_offset_x = self.class::CONTAINER_LABEL_WIDTHS[key]
        end
      end
    end
  end

  def initialize_controls
    initialize_menu_bar_controls
    initialize_item_list_controls
    initialize_property_controls
  end

  def initialize_menu_bar_controls
    container = @containers[:menu_bar]
    menu_bar_buttons.each_with_index do |button, i|
      btn = UIControls::Button.new(MENU_BAR_BUTTON_WIDTH, MENU_BAR_BUTTON_HEIGHT, container.viewport, button[1])
      container.add_control_at(
        button[0],
        MENU_BAR_BUTTON_X + (i * (MENU_BAR_BUTTON_WIDTH + ELEMENT_SPACING)),
        MENU_BAR_BUTTON_Y,
        btn
      )
    end
    # Color scheme
    label = UIControls::Label.new(COLOR_SCHEME_CONTROL_WIDTH, COLOR_SCHEME_CONTROL_HEIGHT,
                                  container.viewport, _INTL("Color scheme"))
    container.add_control_at(:color_scheme_label, COLOR_SCHEME_LABEL_X, COLOR_SCHEME_CONTROL_Y, label)
    menu = UIControls::DropdownList.new(COLOR_SCHEME_CONTROL_WIDTH, COLOR_SCHEME_CONTROL_HEIGHT,
                                        container.viewport, color_scheme_options, @settings[:color_scheme])
    container.add_control_at(:color_scheme, COLOR_SCHEME_CONTROL_X, COLOR_SCHEME_CONTROL_Y, menu)
    # Editor label
    label = UIControls::Label.new(container.width, COLOR_SCHEME_CONTROL_HEIGHT, container.viewport, editor_name)
    label.header = true
    container.add_control_at(:editor_label, 0, COLOR_SCHEME_CONTROL_Y, label)
  end

  def initialize_item_list_controls
    add_item_list_controls(:item_list, ITEM_LIST_ROWS)
  end

  def initialize_property_controls; end

  def initialize_values
    set_all_component_values
  end

  def dispose
    @containers.each_value { |container| container.dispose if container && !container.disposed? }
    @containers.clear
    @graphic_chooser_components&.dispose
    @location_chooser_components&.dispose
    @sprites.each_value { |s| s.dispose if s && !s.disposed? }
    @sprites.clear
    @bitmaps.each_value { |b| b.dispose if b && !b.disposed? }
    @bitmaps.clear
    @viewports.each { |v| v.dispose if v && !v.disposed? }
    @viewports.clear
  end

  #-----------------------------------------------------------------------------

  def menu_bar_buttons
    return [
      [:quit, _INTL("Quit")],
      [:save, _INTL("Save")]
    ]
  end

  def editor_name
    return _INTL("Editor")
  end

  def headers
    return {}
  end

  def item_name_for_item_list(item, number)
    return "[#{number}] #{item.real_name}"
  end

  def new_item_to_add(new_item_id)
    item_hash = {:id => new_item_id}
    ret = GameData.const_get(self.class::GAME_DATA).new(item_hash)
    if ret.respond_to?(:real_name)
      new_name = "New #{self.class::GAME_DATA}"
      ret.instance_variable_set(:@real_name, new_name)
    end
    return ret
  end

  def container_with_control(control)
    ret = nil
    @containers.each_value do |container|
      next if !container.has_control?(control)
      ret = container
      break
    end
    return ret
  end

  def get_control(control)
    container = container_with_control(control)
    return (container) ? container.get_control(control) : nil
  end

  # Generates a list of all files in the given folder and its subfolders which
  # have a file extension that matches one in exts. Removes any files from the
  # list whose filename is the same as one in blacklist (case insensitive) or
  # whose filename matches any Regexp in blacklist.
  def get_all_files_in_folder(folder, exts, blacklist = [])
    ret = []
    Dir.all(folder).each do |f|
      next if !exts.include?(File.extname(f))
      file = f.sub(folder + "/", "")
      file_no_ext = file.sub(File.extname(file), "")
      next if blacklist.any? do |black|
        (black.is_a?(Regexp)) ? file_no_ext[black] : black.upcase == file_no_ext.upcase
      end
      ret.push([file_no_ext, file])
    end
    ret.sort! do |a, b|   # Sorts files in subfolders above ones in main folder
      if a[0][/\//]
        if b[0][/\//]
          next a[0].downcase <=> b[0].downcase
        else
          next -1
        end
      elsif b[0][/\//]
        next 1
      end
      next a[0].downcase <=> b[0].downcase
    end
    return ret
  end

  #-----------------------------------------------------------------------------

  def color_scheme=(value)
    return if @color_scheme == value
    @color_scheme = value
    initialize_bitmaps
    draw_background
    draw_popup_background
    @containers.each_value { |container| container.color_scheme = value }
    refresh
  end

  #-----------------------------------------------------------------------------

  # version is one of: :basic, :rearrange
  def add_item_list_controls(container_id, rows, version = :rearrange, include_filter = true)
    @item_list_version = version
    container = @containers[container_id]
    # Item list
    item_list_width = container.width - (EDGE_SPACING * 2)
    item_list_height = (rows * container.class::LINE_SPACING) + LIST_HEIGHT_PADDING
    list = UIControls::List.new(item_list_width, item_list_height, container.viewport, [])
    container.add_control_at(:item_list, EDGE_SPACING, 0, list)
    filter_height = 0
    if include_filter
      filter_height = container.class::LINE_SPACING - ELEMENT_SPACING
      label_width = 42
      clear_button_width = 52
      text_box_width = container.width - label_width - ELEMENT_SPACING - clear_button_width - EDGE_BUFFER
      container.add_control_at(:filter_label, 0, item_list_height,
                               UIControls::Label.new(label_width, container.class::LINE_SPACING, container.viewport, _INTL("Filter")))
      container.add_control_at(:filter, label_width, item_list_height,
                               UIControls::TextBox.new(text_box_width, container.class::LINE_SPACING, container.viewport, ""))
      container.add_control_at(:clear_filter_button, container.width - clear_button_width - EDGE_BUFFER, item_list_height + 2,
                               UIControls::Button.new(clear_button_width, container.class::INLINE_BUTTON_HEIGHT, container.viewport, _INTL("Clear")))
    end
    # Add and Delete buttons
    button_width = (item_list_width - ELEMENT_SPACING) / 2
    [
      [:add_item, (version == :rearrange) ? _INTL("Insert new") : _INTL("Add")],
      [:delete_item, _INTL("Delete")]
    ].each_with_index do |button, i|
      btn = UIControls::Button.new(button_width, MEDIUM_BUTTON_HEIGHT, container.viewport, button[1])
      container.add_control_at(
        button[0],
        EDGE_BUFFER + (i * (button_width + ELEMENT_SPACING)),
        item_list_height + filter_height + ELEMENT_SPACING,
        btn
      )
    end
    if version == :rearrange
      # Copy and Paste buttons
      button_width = (item_list_width - ELEMENT_SPACING) / 2
      [
        [:copy_item, _INTL("Copy")],
        [:replace_item, _INTL("Replace")]
      ].each_with_index do |button, i|
        btn = UIControls::Button.new(button_width, MEDIUM_BUTTON_HEIGHT, container.viewport, button[1])
        container.add_control_at(
          button[0],
          EDGE_BUFFER + (i * (button_width + ELEMENT_SPACING)),
          item_list_height + filter_height + MEDIUM_BUTTON_HEIGHT + (ELEMENT_SPACING * 2),
          btn
        )
      end
      container.get_control(:replace_item).disable
    end
  end

  def add_flag_controls(container_id, rows, with_checkbox_list = false, checkbox_list_rows = 8, side_by_side = false)
    container = @containers[container_id]
    if with_checkbox_list
      flags_options = []
      self.class::COMMON_FLAGS&.each { |val| flags_options.push([flags_options.length, val]) }
      container.add_labelled_checkbox_list(:common_flags, _INTL("Common flags"), checkbox_list_rows, flags_options, FLAGS_BOX_WIDTH)
    end
    container.pixel_offset += 2
    container.add_labelled_list(:flags, _INTL("Flags"), rows, [], FLAGS_BOX_WIDTH)
    container.add_labelled_text_box_with_button(:flag, _INTL("Edit flag"), "", _INTL("Apply"), FLAGS_BOX_WIDTH, NAME_TEXT_BOX_WIDTH)
    # Flag Add and Delete buttons
    button_pos = container.next_control_position(true)
    # TODO: The -2 here is probably something like (ROW_HEIGHT - INLINE_BUTTON_HEIGHT) / 2.
    button_pos[1] += UIControls::ListedContainer::LINE_SPACING - 2
    button_width = (container.get_control(:flags).width - (ELEMENT_SPACING * 2)) / 2
    [
      [:add_flag, _INTL("Add")],
      [:delete_flag, _INTL("Delete")]
    ].each_with_index do |button, i|
      btn_width = button_width
      btn_width += 1 if (container.get_control(:flags).width - (ELEMENT_SPACING * 2)).odd? && i == 1
      btn = UIControls::Button.new(btn_width, INLINE_BUTTON_HEIGHT, container.viewport, button[1])
      container.add_control_at(
        button[0],
        button_pos[0] + (i * (button_width + (ELEMENT_SPACING * 2))),
        button_pos[1] + (ELEMENT_SPACING * 2),
        btn
      )
    end
    container.increment_row_count
    if with_checkbox_list && side_by_side
      height_before = container.get_control(:delete_flag).y + container.get_control(:delete_flag).height
      height_after = container.get_control(:common_flags).y + container.get_control(:common_flags).height
      distance_up = container.get_control(:flags).y - container.get_control(:common_flags).y
      shift_controls_and_labels([:flags, :flag, :add_flag, :delete_flag],
                                container.width / 2, -distance_up)
      container.increment_row_count(((height_after - height_before) / container.class::LINE_SPACING) + 1)
      container.pixel_offset -= (height_before - height_after) % container.class::LINE_SPACING
    end
  end

  def add_pbs_file_suffix_control(container_id)
    @containers[container_id].add_labelled_text_box(:pbs_file_suffix, _INTL("PBS file suffix"), "", NAME_TEXT_BOX_WIDTH)
  end

  def add_section_line(container_id, add_row = true, adjustment: 0)
    container = @containers[container_id]
    container.increment_row_count if add_row
    container.refresh_scrollbar_range
    padding = UIControls::Label::LEFT_PADDING + 1
    sprite = BitmapSprite.new(container.width, container.class::LINE_SPACING, container.viewport)
    sprite.y = container.total_height + adjustment
    sprite.bitmap.fill_rect(padding, container.class::LINE_SPACING / 2,
                            container.width - padding - 1, 1, get_color_of(:line))
    container.sprites[:"section_line#{sprite.y}"] = sprite
  end

  def shift_controls_and_labels(control_ids, x_offset, y_offset)
    control_ids.each do |ctrl|
      ["", "_label", "_button"].each do |appendix|
        get_control(:"#{ctrl.to_s + appendix}")&.x += x_offset
        get_control(:"#{ctrl.to_s + appendix}")&.y += y_offset
      end
    end
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    @data = load_data("Data/#{GameData.const_get(self.class::GAME_DATA)::DATA_FILENAME}") || {}
  end

  def calculate_local_flags_from_data
    @flags = []   # Array of strings
    @common_flags = []   # Array of booleans (whether each flag in COMMON_FLAGS is ticked)
    return if !@item.respond_to?(:flags)
    @item.flags.each do |flag|
      if self.class::COMMON_FLAGS&.any? { |comflag| comflag.downcase == flag.downcase }
        common_index = self.class::COMMON_FLAGS.index { |comflag| comflag.downcase == flag.downcase }
        @common_flags[common_index] = true
      else
        @flags.push(flag)
      end
    end
  end

  # Returns an array of strings (flags).
  def local_flags_to_data_format
    ret = []
    self.class::COMMON_FLAGS&.each_with_index do |comflag, i|
      ret.push(comflag) if @common_flags[i]
    end
    @flags.each { |flag| ret.push(flag) if flag && flag != "" }
    ret.uniq! { |element| element.downcase }
    return ret
  end

  def replace_data_flags_with_local_flags
    new_flags = local_flags_to_data_format
    @item.flags.clear
    new_flags.each { |flag| @item.flags.push(flag) }
  end

  def set_item(new_item, forced = false)
    return if @item_id == new_item && !forced
    @item_id = new_item
    @item = @data[@item_id]   # An instance of GameData::Whatever
    # TODO: Clear @sub_item and @sub_item_id.
    calculate_local_flags_from_data
    set_all_component_values
    refresh
  end

  def set_sub_item(new_sub_item)
    # TODO: Set @sub_item and @sub_item_id.
  end

  def set_all_component_values; end

  #-----------------------------------------------------------------------------

  def draw_background
    bg_color = get_color_of(:background)
    contrast_color = get_color_of(:line)
    middle_color = get_color_of(:gray_background)
    # Fill the whole screen with white
    @sprites[:background].bitmap.fill_rect(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, bg_color)
    # Outline around containers
    [BASE_CONTAINER_AREAS,
     self.class::CONTAINER_AREAS,
     self.class::SCROLLABLE_CONTAINER_AREAS].each do |areas|
      next if areas.nil?
      areas.each_pair do |key, area|
        new_area = [area[0] + CONTAINER_BORDER, area[1] + CONTAINER_BORDER,
                    area[2] - (CONTAINER_BORDER * 2), area[3] - (CONTAINER_BORDER * 2)]
        new_area[2] = WINDOW_WIDTH - new_area[0] - CONTAINER_BORDER if area[2] < 0
        new_area[3] = WINDOW_HEIGHT - new_area[1] - CONTAINER_BORDER if area[3] < 0
        @sprites[:background].bitmap.border_rect(*new_area, CONTAINER_BORDER, bg_color, contrast_color, middle_color)
      end
    end
  end

  def draw_popup_background
    # Make the pop-up background semi-transparent
    @sprites[:pop_up_background].bitmap.fill_rect(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT, get_color_of(:semi_transparent))
  end

  #-----------------------------------------------------------------------------

  def refresh
    refresh_item_list
  end

  def refresh_item_list
    return if !@data
    item_list = []
    index = -1
    counter = 0
    @data.each_pair do |id, item|
      counter += 1
      item_name = item_name_for_item_list(item, counter)
      next if @filter != "" && !item_name.downcase.include?(@filter.downcase) &&
              !item_name.downcase.gsub("é", "e").include?(@filter.downcase)
      index = item_list.length if id == @item_id
      item_list.push([id, item_name])
    end
    get_control(:item_list).options = item_list
    get_control(:item_list).selected = (index < 0) ? 0 : index
    set_item(item_list.first[0]) if index < 0 && !item_list.empty?
  end

  def refresh_and_set_flags
    replace_data_flags_with_local_flags
    calculate_local_flags_from_data
    container = container_with_control(:flags)
    container.get_control(:common_flags)&.selected = @common_flags
    container.get_control(:flags).options          = @flags
    flag_index = container.get_control(:flags).value
    if flag_index && flag_index > @flags.length - 1
      container.get_control(:flags).selected = @flags.length - 1
    end
    # Set the flag text box's value to equal the selected flag
    flag_index = container.get_control(:flags).value
    if flag_index && flag_index >= 0
      container.get_control(:flag).value = @flags[flag_index] || ""
    else
      container.get_control(:flag).value = ""
    end
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_pbs_file_suffix(property)
    return if apply_changed_flags(property)
    case property
    when :quit
      case confirm_cancel_message(_INTL("Do you want to save changes?"))
      when :yes
        apply_changed_property(:save)
        @quit = true
      when :no
        @quit = true
      end
      return if @quit   # Don't need to refresh the screen
    when :save
      save_data(@data, "Data/#{GameData.const_get(self.class::GAME_DATA)::DATA_FILENAME}")
      GameData.const_get(self.class::GAME_DATA).load
      Compiler.write_pbs_file(self.class::GAME_DATA)
    when :color_scheme
      @settings[:color_scheme] = @containers[:menu_bar].get_control(property).value
      Debug.save_settings(@settings)
      self.color_scheme = @settings[:color_scheme]
    when :item_list
      new_val = get_control(property).value
      set_item(new_val) if new_val != @item_id
    when :clear_filter_button
      get_control(:filter).value = ""
      update_filter
    when :add_item
      case @item_list_version
      when :basic
        new_item_id = @data.keys.max + 1
        new_item = GameData.const_get(self.class::GAME_DATA).new({
          :id => new_item_id
        })
        @data[new_item_id] = new_item
      when :rearrange
        new_item_id = :"NEW#{self.class::GAME_DATA.to_s.upcase}"
        if @data.keys.include?(new_item_id)
          1000.times do |i|
            next if @data.keys.include?(:"#{new_item_id}_#{i + 1}")
            new_item_id = :"#{new_item_id}_#{i + 1}"
            break
          end
        end
        if @data.keys.include?(new_item_id)
          raise _INTL("Couldn't find an unused item ID (checked {1}_1 to {1}_1000).", new_item_id)
        end
        new_item = new_item_to_add(new_item_id)
        # Create new data hash which includes the item item in the appropriate
        # position
        # TODO: https://stackoverflow.com/questions/17236816/inserting-an-entry-in-ruby-hash-at-specific-position
        item_index = @data.keys.index(@item_id)
        new_data_hash = {}
        (0..item_index).each do |i|
          new_data_hash[@data.keys[i]] = @data[@data.keys[i]]
        end
        new_data_hash[new_item_id] = new_item
        if item_index + 1 < @data.keys.length - 1
          ((item_index + 1)...@data.keys.length).each do |i|
            new_data_hash[@data.keys[i]] = @data[@data.keys[i]]
          end
        end
        @data = new_data_hash
      end
      set_item(new_item_id)
    when :delete_item
      if @data.length > 1
        if confirm_message(_INTL("Are you sure you want to delete this?"))
          item_index = @data.keys.index(@item_id)
          @data.delete(@item_id)
          set_item(@data.keys[item_index] || @data.keys.last)
        end
      else
        message(_INTL("You can't delete the last one!"))
      end
    when :copy_item
      @copied_item = Marshal.load(Marshal.dump(@item))
      get_control(:replace_item).enable
    when :replace_item
      if @copied_item
        new_item_id = @copied_item.id
        if @data.keys.include?(new_item_id)
          1000.times do |i|
            next if @data.keys.include?(:"#{new_item_id}_#{i + 1}")
            new_item_id = :"#{new_item_id}_#{i + 1}"
            break
          end
        end
        if @data.keys.include?(new_item_id)
          raise _INTL("Couldn't find an unused item ID (checked {1}_1 to {1}_1000).", new_item_id)
        end
        @copied_item.instance_variable_set(:@id, new_item_id)
        @data = @data.replace_key(@item_id, new_item_id)
        @data[new_item_id] = @copied_item
        @copied_item = nil
        set_item(new_item_id, true)
        get_control(:replace_item).disable
      end
    when :item_id
      new_val = get_control(property).value
      if new_val != @item_id
        if @data.keys.none?(new_val)
          @item.instance_variable_set(:@id, new_val)
          @data = @data.replace_key(@item_id, new_val)
          set_item(new_val)
        else
          pbPlayBuzzerSE
          get_control(property).value = @item_id
        end
      end
    when :item_name
      new_val = get_control(property).value
      if new_val != @item.real_name
        @item.instance_variable_set(:@real_name, new_val)
        refresh_item_list
      end
    when :item_description
      new_val = get_control(property).value
      @item.instance_variable_set(:@real_description, new_val)
    end
    if self.class.const_defined?(:BASIC_PROPERTY_SETS) && self.class::BASIC_PROPERTY_SETS[property]
      new_val = get_control(property).value
      @item.instance_variable_set(self.class::BASIC_PROPERTY_SETS[property], new_val)
    end
  end

  def apply_changed_pbs_file_suffix(property)
    case property
    when :pbs_file_suffix
      new_val = get_control(property).value
      @item.instance_variable_set(:@pbs_file_suffix, new_val)
    else
      return false
    end
    return true
  end

  def apply_changed_flags(property)
    container = container_with_control(:flags)
    return false if container.nil?
    case property
    when :common_flags
      @common_flags = container.get_control(property).value || []
      refresh_and_set_flags
    when :flags
      flag_index = container.get_control(property).value
      if flag_index && flag_index >= 0
        container.get_control(:flag).value = @flags[flag_index] || ""
      else
        container.get_control(:flag).value = ""   # Shouldn't be possible to get here
      end
    when :flag_button   # Apply
      flag_index = container.get_control(:flags).value
      if flag_index && flag_index >= 0
        if container.get_control(:flag).value == ""
          apply_changed_flags(:delete_flag)
        elsif @flags.include?(container.get_control(:flag).value)
          container.get_control(:flags).selected = @flags.index(container.get_control(:flag).value)
        else
          if flag_index && flag_index >= 0
            @flags[flag_index] = container.get_control(:flag).value
            refresh_and_set_flags
          end
        end
      else
        apply_changed_flags(:add_flag)
      end
    when :add_flag
      if container.get_control(:flag).value != ""
        if @flags.include?(container.get_control(:flag).value)
          container.get_control(:flags).selected = @flags.index(container.get_control(:flag).value)
        else
          @flags.push(container.get_control(:flag).value)
          container.get_control(:flags).selected = @flags.length - 1
          refresh_and_set_flags
        end
      end
    when :delete_flag
      flag_index = container.get_control(:flags).value
      if flag_index && flag_index >= 0
        @flags.delete_at(flag_index)
        refresh_and_set_flags
      end
    else
      return false
    end
    return true
  end

  #-----------------------------------------------------------------------------

  def update_input
    return if @containers.any? { |key, container| container.busy? }
    return if !container_with_control(:item_list)
    if Input.repeat?(Input::UP)
      idx = get_control(:item_list).selected
      if idx > 0
        get_control(:item_list).selected -= 1
        apply_changed_property(:item_list)
      end
    elsif Input.repeat?(Input::DOWN)
      idx = get_control(:item_list).selected
      if idx < get_control(:item_list).options.length - 1
        get_control(:item_list).selected += 1
        apply_changed_property(:item_list)
      end
    end
  end

  def update_filter
    return if !container_with_control(:filter)
    return if @filter == get_control(:filter).value
    @filter = get_control(:filter).value
    refresh_item_list
  end

  def update
    @containers.each_value { |container| container.update }
    found_changed = false
    @containers.each_value do |container|
      next if !container.changed?
      found_changed = true
      container.changed_controls.each_pair do |property, value|
        apply_changed_property(property)
      end
      container.clear_changed
    end
    update_input if !found_changed
    update_filter
  end

  #-----------------------------------------------------------------------------

  def run
    Input.text_input = false
    loop do
      Graphics.update
      Input.update
      update
      break if !@containers.any? { |key, container| container.busy? } && @quit
    end
    dispose
  end
end

#===============================================================================
#
#===============================================================================
module Debug::PBSEditor; end
