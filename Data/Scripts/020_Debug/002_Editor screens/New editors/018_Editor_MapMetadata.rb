#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::MapMetadata < Debug::EditorBase
  GAME_DATA              = :MapMetadata
  MAP_METADATA_LIST_ROWS = 25
  COMMON_FLAGS           = ["IceRock",
                            "MossRock",
                            "Magnetic",
                            "DistortionWorld",
                            "NoPhoneSignal",
                            "DisableBoxLink",
                            "HideEncountersInPokedex",
                            "CertainCaptures",
                            "ScaleWildEncounterLevels"]
  BASIC_PROPERTY_SETS    = {   # Basic way of setting a changed property
    :mm_announce_location => :@announce_location,
    :mm_outdoor_map       => :@outdoor_map,
    :mm_dark_map          => :@dark_map,
    :mm_safari_map        => :@safari_map,
    :mm_random_dungeon    => :@random_dungeon,
    :mm_can_bicycle       => :@can_bicycle,
    :mm_always_bicycle    => :@always_bicycle,
    :mm_no_reflections    => :@no_reflections,
    :mm_still_reflections => :@still_reflections,
    :mm_snap_edges        => :@snap_edges
  }

  ITEM_LIST_CONTAINER_X       = 0
  ITEM_LIST_CONTAINER_Y       = MENU_BAR_Y + MENU_BAR_HEIGHT
  ITEM_LIST_CONTAINER_WIDTH   = 210
  ITEM_LIST_CONTAINER_HEIGHT  = -1   # All remaining height
  PROPERTIES_CONTAINER_X      = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH
  PROPERTIES_CONTAINER_Y      = ITEM_LIST_CONTAINER_Y
  PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height

  REGION_MAP_SIZE             = UI::TownMapVisuals::MAP_SIZE
  REGION_MAP_BORDER           = 2
  REGION_MAP_FILE_LIST_X      = EDGE_SPACING
  REGION_MAP_FILE_LIST_Y      = HEADER_HEIGHT
  REGION_MAP_FILE_LIST_WIDTH  = BIG_BUTTON_WIDTH
  REGION_MAP_FILE_LIST_HEIGHT = (ROW_HEIGHT * 5) + (UIControls::List::LIST_FRAME_THICKNESS * 2)
  REGION_MAP_WINDOW_WIDTH     = REGION_MAP_FILE_LIST_X + REGION_MAP_FILE_LIST_WIDTH + (ELEMENT_SPACING + (REGION_MAP_BORDER * 3)) + REGION_MAP_SIZE[0] + 1 + SCROLLBAR_THICKNESS + EDGE_SPACING
  REGION_MAP_WINDOW_HEIGHT    = REGION_MAP_FILE_LIST_Y + REGION_MAP_SIZE[1] + (REGION_MAP_BORDER * 3) + 1 + SCROLLBAR_THICKNESS + EDGE_SPACING

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  CONTAINER_AREAS = {
    :item_list => [ITEM_LIST_CONTAINER_X, ITEM_LIST_CONTAINER_Y, ITEM_LIST_CONTAINER_WIDTH, ITEM_LIST_CONTAINER_HEIGHT]
  }
  SCROLLABLE_CONTAINER_AREAS = {
    :properties => [PROPERTIES_CONTAINER_X, PROPERTIES_CONTAINER_Y, PROPERTIES_CONTAINER_WIDTH, PROPERTIES_CONTAINER_HEIGHT]
  }
  CONTAINER_LABEL_WIDTHS = {
    :properties => 160,
  }

  TOWN_MAP_FOLDER             = "Graphics/UI/Town Map/"
  BATTLE_BACKGROUND_FOLDER    = "Graphics/Battlebacks/"
  BATTLE_BACKGROUND_BLACKLIST = [/_base0$/, /_base1$/, /_message$/,
                                 /_eve_bg$/, /_night_bg$/]
  LOCATION_SIGN_FOLDER        = "Graphics/UI/Location/"

  def initialize_viewports
    super
    town_map_x = (WINDOW_WIDTH - REGION_MAP_WINDOW_WIDTH) / 2
    town_map_x += REGION_MAP_FILE_LIST_X + REGION_MAP_FILE_LIST_WIDTH + ELEMENT_SPACING + REGION_MAP_BORDER
    town_map_y = (WINDOW_HEIGHT - REGION_MAP_WINDOW_HEIGHT) / 2
    town_map_y += REGION_MAP_FILE_LIST_Y + REGION_MAP_BORDER
    @town_map_viewport = Viewport.new(town_map_x, town_map_y, *REGION_MAP_SIZE)
    @town_map_viewport.z = @pop_up_viewport.z + 50
    @viewports.push(@town_map_viewport)
  end

  def initialize_controls
    super   # Menu bar
    initialize_map_metadata_list_controls
    initialize_property_controls
  end

  def initialize_bitmaps
    return if @bitmaps[:point]
    btmp_width = 6
    btmp_height = 6
    # Point and selected point bitmaps
    btmp_graphic = %w[
      . . . . . .
      . . . . X X
      . . . X - -
      . . X - X X
      . X - X ~ ~
      . X - X ~ ~
    ]
    @bitmaps[:point] = Bitmap.new(btmp_width * 2, btmp_height * 2) if !@bitmaps[:point]
    @bitmaps[:selected_point] = Bitmap.new(btmp_width * 2, btmp_height * 2) if !@bitmaps[:selected_point]
    btmps = [@bitmaps[:point], @bitmaps[:selected_point]]
    bg_color = get_color_of(:background)
    unsel_color = Color.new(128, 128, 128)
    sel_color = Color.new(192, 0, 0)
    btmp_graphic.length.times do |i|
      next if btmp_graphic[i] == "."
      btmps.each_with_index do |btmp, j|
        if j == 0
          clr = (btmp_graphic[i] == "-") ? unsel_color : bg_color
        else
          clr = (["-", "~"].include?(btmp_graphic[i])) ? sel_color : bg_color
        end
        pixel_x = i % btmp_width
        pixel_y = i / btmp_width
        btmp.fill_rect(pixel_x, pixel_y, 1, 1, clr)
        btmp.fill_rect(btmp.width - 1 - pixel_x, pixel_y, 1, 1, clr)
        btmp.fill_rect(pixel_x, btmp.height - 1 - pixel_y, 1, 1, clr)
        btmp.fill_rect(btmp.width - 1 - pixel_x, btmp.height - 1 - pixel_y, 1, 1, clr)
      end
    end
  end

  def initialize_map_metadata_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, MAP_METADATA_LIST_ROWS)
  end

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_fitted_number_text_box(:item_id, _INTL("Map number"), 0, 999, 0)
    container.add_labelled_text_box(:item_name, _INTL("Map name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_label_with_button(:mm_position_size, _INTL("Position in Town Map"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    shift_controls_and_labels([:mm_position_size],
                              container.width / 2, -container.class::LINE_SPACING * 2)
    container.row_count -= 1
    @weathers = Debug.weathers_to_hash(true)
    container.add_labelled_dropdown_list(:mm_weather, _INTL("Weather"), @weathers, 0, NAME_TEXT_BOX_WIDTH - UIControls::NumberTextBox::TEXT_BOX_WIDTH - 4)
    container.get_control(:mm_weather).max_rows = [@weathers.length, 20].min
    container.add_number_text_box(:mm_weather_probability, 0, 100, 0)
    shift_controls_and_labels([:mm_weather_probability],
                              container.get_control(:mm_weather).x + container.get_control(:mm_weather).width + 4,
                              -container.class::LINE_SPACING)
    container.row_count -= 1
    container.add_labelled_label_with_button(:mm_location_sign, _INTL("Location sign"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_checkbox(:mm_announce_location, _INTL("Shows signpost?"), false)
    shift_controls_and_labels([:mm_location_sign, :mm_announce_location],
                              container.width / 2, -container.class::LINE_SPACING * 2)
    container.row_count -= 2
    add_section_line(:properties)
    container.add_labelled_checkbox(:mm_outdoor_map, _INTL("Outdoor map?"), false)
    container.add_labelled_checkbox(:mm_dark_map, _INTL("Has darkness circle?"), false)
    container.add_labelled_checkbox(:mm_safari_map, _INTL("In Safari Zone?"), false)
    container.add_labelled_checkbox(:mm_can_bicycle, _INTL("Can use Bicycle?"), false)
    container.add_labelled_checkbox(:mm_always_bicycle, _INTL("Always use Bicycle?"), false)
    container.add_labelled_checkbox(:mm_random_dungeon, _INTL("Randomly generated?"), false)
    shift_controls_and_labels([:mm_can_bicycle, :mm_always_bicycle, :mm_random_dungeon],
                              container.width / 3, -container.class::LINE_SPACING * 3)
    container.row_count -= 3
    container.add_labelled_checkbox(:mm_no_reflections, _INTL("Hide reflections?"), false)
    container.add_labelled_checkbox(:mm_still_reflections, _INTL("Still reflections?"), false)
    container.add_labelled_checkbox(:mm_snap_edges, _INTL("Snap view to edges?"), false)
    shift_controls_and_labels([:mm_no_reflections, :mm_still_reflections, :mm_snap_edges],
                              container.width * 2 / 3, -container.class::LINE_SPACING * 3)
    container.row_count -= 3
    add_section_line(:properties)
    container.add_labelled_label_with_button(:mm_dive_map, _INTL("Dive map"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:mm_teleport_destination, _INTL("Teleport destination"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    shift_controls_and_labels([:mm_teleport_destination],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    add_section_line(:properties)
    @environments = Debug.environments_to_hash(true)
    container.add_labelled_dropdown_list(:mm_battle_environment, _INTL("Battle environment"), @environments, 0, NAME_TEXT_BOX_WIDTH)
    container.get_control(:mm_battle_environment).max_rows = [@environments.length, 20].min
    container.add_labelled_label_with_button(:mm_battle_background, _INTL("Battle background"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:mm_wild_capture_me, _INTL("Wild capture ME"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    shift_controls_and_labels([:mm_wild_capture_me],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    container.add_labelled_label_with_button(:mm_wild_battle_bgm, _INTL("Wild battle BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:mm_wild_victory_bgm, _INTL("Wild victory BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    shift_controls_and_labels([:mm_wild_victory_bgm],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    container.add_labelled_label_with_button(:mm_trainer_battle_bgm, _INTL("Trainer battle BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:mm_trainer_victory_bgm, _INTL("Trainer victory BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    shift_controls_and_labels([:mm_trainer_victory_bgm],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    add_section_line(:properties)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 10), true)
    add_section_line(:properties, adjustment: 2)
    add_pbs_file_suffix_control(:properties)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Map Metadata Editor")
  end

  def headers
    return {
      :item_list  => _INTL("Maps"),
      :properties => _INTL("Map metadata properties")
    }
  end

  def item_name_for_item_list(item, number)
    map_infos = pbLoadMapInfos
    map_name = map_infos[item.id]&.name || "???"
    return "[#{item.id}] #{map_name}"
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data.register(GameData.const_get(self.class::GAME_DATA).new({:id => :NEWMAPMETADATA})) if @data.empty?
  end

  def set_all_component_values
    container = @containers[:properties]
    container.get_control(:item_id).value                 = @item_id
    container.get_control(:item_name).value               = @item.real_name || pbGetBasicMapNameFromId(@item_id)
    container.get_control(:mm_position_size).value        = Debug.town_map_position_and_size(*@item.town_map_position, *@item.town_map_size)
    container.get_control(:mm_weather).value              = (@item.weather) ? @item.weather[0] : :None
    container.get_control(:mm_weather_probability).value  = (@item.weather) ? @item.weather[1] : 0
    container.get_control(:mm_location_sign).value        = @item.location_sign || "---"
    container.get_control(:mm_announce_location).value    = @item.announce_location
    container.get_control(:mm_outdoor_map).value          = @item.outdoor_map
    container.get_control(:mm_dark_map).value             = @item.dark_map
    container.get_control(:mm_safari_map).value           = @item.safari_map
    container.get_control(:mm_random_dungeon).value       = @item.random_dungeon
    container.get_control(:mm_can_bicycle).value          = @item.can_bicycle
    container.get_control(:mm_always_bicycle).value       = @item.always_bicycle
    container.get_control(:mm_no_reflections).value       = @item.no_reflections
    container.get_control(:mm_still_reflections).value    = @item.still_reflections
    container.get_control(:mm_snap_edges).value           = @item.snap_edges
    container.get_control(:mm_dive_map).value             = Debug.map_name(@item.dive_map_id)
    container.get_control(:mm_teleport_destination).value = Debug.map_name_and_coordinates(*@item.teleport_destination)
    container.get_control(:mm_battle_environment).value   = @item.battle_environment || :None
    container.get_control(:mm_battle_background).value    = @item.battle_background || "---"
    container.get_control(:mm_wild_battle_bgm).value      = @item.wild_battle_BGM || "---"
    container.get_control(:mm_trainer_battle_bgm).value   = @item.trainer_battle_BGM || "---"
    container.get_control(:mm_wild_victory_bgm).value     = @item.wild_victory_BGM || "---"
    container.get_control(:mm_trainer_victory_bgm).value  = @item.trainer_victory_BGM || "---"
    container.get_control(:mm_wild_capture_me).value      = @item.wild_capture_ME || "---"
    container.get_control(:pbs_file_suffix).value         = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected        = @common_flags
    container.get_control(:flags).options                 = @flags
    container.get_control(:flags).selected                = -1
    container.get_control(:flag).value                    = ""
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_map_metadata_property(property)
    super   # PBS file suffix, flags, common controls/properties
  end

  def apply_changed_map_metadata_property(property)
    container = @containers[:properties]
    case property
    when :mm_position_size_button
      pos = @item.town_map_position || [0, 0, 0]
      size = @item.town_map_size || [1, "1"]
      new_vals = choose_town_map_position_and_size(*pos, *size)
      if !new_vals.nil?   # Wasn't cancelled
        new_pos = nil
        new_size = nil
        if new_vals.is_a?(Array) && new_vals[0] >= 0
          new_pos = [new_vals[0], new_vals[1], new_vals[2]]
          new_size = [new_vals[3], new_vals[4]] if new_vals[4].length > 1
        end
        @item.instance_variable_set(:@town_map_position, new_pos)
        @item.instance_variable_set(:@town_map_size, new_size)
        container.get_control(:mm_position_size).value = town_map_position_and_size(*@item.town_map_position, *@item.town_map_size)
      end
    when :mm_weather, :mm_weather_probability
      new_type = container.get_control(:mm_weather).value
      new_chance = container.get_control(:mm_weather_probability).value
      new_val = [new_type, new_chance]
      if property == :mm_weather
        new_val = nil if new_type == :None
      else   # :mm_weather_probability
        new_val = nil if new_chance == 0
      end
      new_val[1] = 100 if new_val && new_val[1] == 0
      @item.instance_variable_set(:@weather, new_val)
      container.get_control(:mm_weather).value             = (@item.weather) ? @item.weather[0] : :None
      container.get_control(:mm_weather_probability).value = (@item.weather) ? @item.weather[1] : 0
    when :mm_location_sign_button
      new_val = choose_graphic_file(LOCATION_SIGN_FOLDER, @item.location_sign, [], true) || ""
      @item.instance_variable_set(:@location_sign, nil_or_empty?(new_val) ? nil : new_val)
      container.get_control(:mm_location_sign).value = @item.location_sign || "---"
    when :mm_dive_map_button
      dive_map = [@item.dive_map_id || 0, 0, 0]
      # TODO: Ideally don't let the player choose coordinates in the pop-up
      #       because they're unused.
      new_dive_map = choose_map_location(*dive_map, true)
      if new_dive_map != dive_map
        @item.instance_variable_set(:@dive_map_id, (new_dive_map[0] == 0) ? nil : new_dive_map[0])
        container.get_control(:mm_dive_map).value = map_name(@item.dive_map_id)
      end
    when :mm_teleport_destination_button
      teleport_spot = @item.teleport_destination || [0, 0, 0]
      new_teleport_spot = choose_map_location(*teleport_spot, true)
      if new_teleport_spot != teleport_spot
        @item.instance_variable_set(:@teleport_destination, (new_teleport_spot[0] == 0) ? nil : new_teleport_spot)
        container.get_control(:mm_teleport_destination).value = map_name_and_coordinates(*@item.teleport_destination)
      end
    when :mm_battle_environment
      new_val = get_control(property).value
      @item.instance_variable_set(:@battle_environment, (new_val == :None) ? nil : new_val)
    when :mm_battle_background_button
      sel = (@item.battle_background) ? @item.battle_background + "_bg": nil
      new_val = choose_graphic_file(BATTLE_BACKGROUND_FOLDER, sel, BATTLE_BACKGROUND_BLACKLIST, true) || ""
      new_val.gsub!(/_bg$/, "") if !nil_or_empty?(new_val)
      @item.instance_variable_set(:@battle_background, nil_or_empty?(new_val) ? nil : new_val)
      container.get_control(:mm_battle_background).value = @item.battle_background || "---"
    when :mm_wild_battle_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.wild_battle_BGM, [], true) || ""
      @item.instance_variable_set(:@wild_battle_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:mm_wild_battle_bgm).value = @item.wild_battle_BGM || "---"
    when :mm_trainer_battle_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.trainer_battle_BGM, [], true) || ""
      @item.instance_variable_set(:@trainer_battle_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:mm_trainer_battle_bgm).value = @item.trainer_battle_BGM || "---"
    when :mm_wild_victory_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.wild_victory_BGM, [], true) || ""
      @item.instance_variable_set(:@wild_victory_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:mm_wild_victory_bgm).value = @item.wild_victory_BGM || "---"
    when :mm_trainer_victory_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.trainer_victory_BGM, [], true) || ""
      @item.instance_variable_set(:@trainer_victory_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:mm_trainer_victory_bgm).value = @item.trainer_victory_BGM || "---"
    when :mm_wild_capture_me_button
      new_val = choose_audio_file(ME_FOLDER, @item.wild_capture_ME, [], true) || ""
      @item.instance_variable_set(:@wild_capture_ME, (new_val == "") ? nil : new_val)
      container.get_control(:mm_wild_capture_me).value = @item.wild_capture_ME || "---"
    else
      return false
    end
    return true
  end

  #-----------------------------------------------------------------------------

  def create_town_map_positioner_controls
    return @town_map_positioner_components if @town_map_positioner_components
    container = UIControls::ListedContainer.new(
      (Graphics.width - REGION_MAP_WINDOW_WIDTH) / 2,
      (Graphics.height - REGION_MAP_WINDOW_HEIGHT) / 2,
      REGION_MAP_WINDOW_WIDTH, REGION_MAP_WINDOW_HEIGHT, @pop_up_viewport
    )
    @town_map_positioner_components = container
    # Header
    label = UIControls::Label.new(REGION_MAP_WINDOW_WIDTH, HEADER_HEIGHT, container.viewport, _INTL("Choose a region and position"))
    label.header = true
    container.add_control_at(:header,
                             container.x + HEADER_OFFSET_X,
                             container.y + HEADER_OFFSET_Y,
                             label)
    # List of regions
    list = UIControls::List.new(REGION_MAP_FILE_LIST_WIDTH, REGION_MAP_FILE_LIST_HEIGHT, container.viewport, [])
    container.add_control_at(:list,
                             container.x + REGION_MAP_FILE_LIST_X,
                             container.y + REGION_MAP_FILE_LIST_Y,
                             list)
    # Clickable area over map
    map_x = container.get_control(:list).x + container.get_control(:list).width + ELEMENT_SPACING + REGION_MAP_BORDER
    map_y = container.get_control(:list).y + REGION_MAP_BORDER
    container.add_control_at(:map_control, map_x, map_y,
                             UIControls::ClickableArea.new(*REGION_MAP_SIZE, container.viewport, false))
    container.get_control(:map_control).changed_upon_click = true
    # Vertical scrollbar
    container.add_control_at(:v_scrollbar, map_x + REGION_MAP_SIZE[0] + REGION_MAP_BORDER + 1, map_y,
                             UIControls::Scrollbar.new(REGION_MAP_SIZE[1], container.viewport, :vertical))
    # Horizontal scrollbar
    container.add_control_at(:h_scrollbar, map_x, map_y + REGION_MAP_SIZE[1] + REGION_MAP_BORDER + 1,
                             UIControls::Scrollbar.new(REGION_MAP_SIZE[0], container.viewport, :horizontal))
    # Buttons
    [[:ok, _INTL("OK")], [:cancel, _INTL("Cancel")]].each_with_index do |option, i|
      btn = UIControls::Button.new(BIG_BUTTON_WIDTH, BIG_BUTTON_HEIGHT, container.viewport, option[1])
      container.add_control_at(option[0],
                               container.x + EDGE_BUFFER,
                               container.y + container.height - BIG_BUTTON_HEIGHT - EDGE_BUFFER - ((1 - i) * (BIG_BUTTON_HEIGHT + ELEMENT_SPACING)),
                               btn
      )
    end
    return container
  end

  def choose_town_map_position_and_size(selected_region, selected_x, selected_y, selected_width, selected_pattern)
    occupied_squares = []
    selected_height = (selected_pattern.length.to_f / selected_width).ceil
    selected_width.times do |i|
      selected_height.times do |j|
        next if selected_pattern[i + (j * selected_width), 1].to_i == 0   # Point isn't part of map
        occupied_squares.push([selected_x + i, selected_y + j])
      end
    end
    # Show pop-up window
    @sprites[:pop_up_background].visible = true   # Semi-transparent black overlay
    bg_sprite = create_pop_up_window(REGION_MAP_WINDOW_WIDTH, REGION_MAP_WINDOW_HEIGHT)
    # Create container and controls
    container = create_town_map_positioner_controls
    container.visible = true
    list = container.get_control(:list)
    # Get a list of regions
    list = container.get_control(:list)
    all_regions = Debug.regions_to_hash(true)
    # Set control values
    list.options = all_regions
    list.selected = all_regions.keys.index(selected_region)
    # Draw border around Town Map and scrollbars
    town_map_area_x = CONTAINER_BORDER - container.x + list.x + list.width + ELEMENT_SPACING + REGION_MAP_BORDER
    town_map_area_y = CONTAINER_BORDER - container.y + list.y + REGION_MAP_BORDER
    bg_sprite.bitmap.outline_rect(town_map_area_x - REGION_MAP_BORDER,
                                  town_map_area_y - REGION_MAP_BORDER,
                                  REGION_MAP_SIZE[0] + (REGION_MAP_BORDER * 2),
                                  REGION_MAP_SIZE[1] + (REGION_MAP_BORDER * 2),
                                  get_color_of(:line))
    bg_sprite.bitmap.outline_rect(container.get_control(:v_scrollbar).x + 1 - container.x,
                                  container.get_control(:v_scrollbar).y + 1 - container.y,
                                  SCROLLBAR_THICKNESS + (REGION_MAP_BORDER * 2),
                                  REGION_MAP_SIZE[1] + (REGION_MAP_BORDER * 2),
                                  get_color_of(:line))
    bg_sprite.bitmap.outline_rect(container.get_control(:h_scrollbar).x + 1 - container.x,
                                  container.get_control(:h_scrollbar).y + 1 - container.y,
                                  REGION_MAP_SIZE[0] + (REGION_MAP_BORDER * 2),
                                  SCROLLBAR_THICKNESS + (REGION_MAP_BORDER * 2),
                                  get_color_of(:line))
    bg_sprite.bitmap.outline_rect(container.get_control(:v_scrollbar).x + 1 - container.x,
                                  container.get_control(:h_scrollbar).y + 1 - container.y,
                                  SCROLLBAR_THICKNESS + (REGION_MAP_BORDER * 2),
                                  SCROLLBAR_THICKNESS + (REGION_MAP_BORDER * 2),
                                  get_color_of(:line))
    bg_sprite.bitmap.fill_rect(container.get_control(:v_scrollbar).x + REGION_MAP_BORDER + 1 - container.x,
                               container.get_control(:h_scrollbar).y + REGION_MAP_BORDER + 1 - container.y,
                               SCROLLBAR_THICKNESS,
                               SCROLLBAR_THICKNESS,
                               get_color_of(:gray_background))
    # Create Town Map sprite
    map_sprites = [IconSprite.new(0, 0, @town_map_viewport)]
    # Create lambda function that refreshes the sprite preview
    set_region_graphic = lambda do |sprites, region_id|
      if !region_id || !GameData::TownMap.exists?(region_id)
        sprites[0].setBitmap(nil)
        next
      end
      region_data = GameData::TownMap.get(region_id)
      sprites[0].setBitmap(TOWN_MAP_FOLDER + region_data.filename)
      container.get_control(:v_scrollbar).range = [sprites[0].height || 1, 1].max
      container.get_control(:v_scrollbar).slider_top = 0
      container.get_control(:h_scrollbar).range = [sprites[0].width || 1, 1].max
      container.get_control(:h_scrollbar).slider_top = 0
      sprites[1]&.dispose
      sprites[1] = BitmapSprite.new(sprites[0].width, sprites[0].height, @town_map_viewport)
      sprites[1].z = 1
      Settings::REGION_MAP_EXTRAS.each do |graphic|
        next if graphic[0] != region_id
        sprites[1].draw_image(
          TOWN_MAP_FOLDER + graphic[4],
          (graphic[2] * region_data.point_size[0]) + region_data.margins[0],
          (graphic[3] * region_data.point_size[1]) + region_data.margins[1]
        )
      end
      sprites[2]&.dispose
      sprites[2] = BitmapSprite.new(sprites[0].width, sprites[0].height, @town_map_viewport)
      sprites[2].z = 1
    end
    draw_occupied_squares = lambda do |sprite, region_id|
      sprite.bitmap.clear
      next if !region_id
      next if !GameData::TownMap.exists?(region_id)
      region_data = GameData::TownMap.get(region_id)
      blt_offset = [(region_data.point_size[0] - @bitmaps[:selected_point].width) / 2,
                    (region_data.point_size[1] - @bitmaps[:selected_point].height) / 2]
      occupied_squares.each do |square|
        sprite.bitmap.blt((square[0] * region_data.point_size[0]) + region_data.margins[0] + blt_offset[0],
                          (square[1] * region_data.point_size[1]) + region_data.margins[1] + blt_offset[1],
                          @bitmaps[:selected_point], Rect.new(0, 0, @bitmaps[:selected_point].width, @bitmaps[:selected_point].height))
      end
    end
    set_region_graphic.call(map_sprites, list.value)
    draw_occupied_squares.call(map_sprites[2], list.value)
    # Interaction loop
    ret = nil
    loop do
      Graphics.update
      Input.update
      container.update
      # Check if other controls have changed
      if container.changed?
        container.changed_controls.each_pair do |ctrl, value|
          case ctrl
          when :ok
            ret = list.value
          when :cancel
            ret = -2
          when :list
            set_region_graphic.call(map_sprites, list.value)
            draw_occupied_squares.call(map_sprites[2], list.value)
          when :map_control
            map_pos = container.get_control(:map_control).mouse_pos
            if map_pos && map_pos[0]
              region_data = GameData::TownMap.try_get(list.value)
              if region_data
                new_coordinate_x = (map_pos[0] + @town_map_viewport.ox - region_data.margins[0]) / region_data.point_size[0]
                new_coordinate_y = (map_pos[1] + @town_map_viewport.oy - region_data.margins[1]) / region_data.point_size[1]
                if new_coordinate_x >= 0 && new_coordinate_x < region_data.size[0] &&
                   new_coordinate_y >= 0 && new_coordinate_y < region_data.size[1]
                  if occupied_squares.include?([new_coordinate_x, new_coordinate_y])
                    occupied_squares.delete([new_coordinate_x, new_coordinate_y])
                  else
                    occupied_squares.push([new_coordinate_x, new_coordinate_y])
                  end
                  draw_occupied_squares.call(map_sprites[2], list.value)
                end
              end
            end
          end
          container.clear_changed
        end
        break if ret
        container.repaint
      end
      # Check for scrollbar changes/mouse scroll wheel moved
      if container.get_control(:map_control).mouse_in_control?
        wheel_v = Input.scroll_v
        if wheel_v > 0   # Scroll up
          if Input.pressex?(:LSHIFT) || Input.pressex?(:RSHIFT) || !container.get_control(:v_scrollbar).can_scroll?
            container.get_control(:h_scrollbar).slider_top -= UIControls::Scrollbar::SCROLL_DISTANCE
          else
            container.get_control(:v_scrollbar).slider_top -= UIControls::Scrollbar::SCROLL_DISTANCE
          end
        elsif wheel_v < 0   # Scroll down
          if Input.pressex?(:LSHIFT) || Input.pressex?(:RSHIFT) || !container.get_control(:v_scrollbar).can_scroll?
            container.get_control(:h_scrollbar).slider_top += UIControls::Scrollbar::SCROLL_DISTANCE
          else
            container.get_control(:v_scrollbar).slider_top += UIControls::Scrollbar::SCROLL_DISTANCE
          end
        end
      end
      @town_map_viewport.oy = container.get_control(:v_scrollbar).position
      @town_map_viewport.ox = container.get_control(:h_scrollbar).position
      # Disable OK button if nothing in the list is selected
      container.get_control(:ok).enabled = !list.value.nil?
      # Cancel with Esc key
      if !container.busy? && Input.triggerex?(:ESCAPE)
        ret = -2
        break
      end
    end
    # Dispose and return
    bg_sprite.dispose
    map_sprites.each { |s| s.dispose }
    map_sprites.clear
    container.visible = false
    @sprites[:pop_up_background].visible = false
    # Return value(s)
    return nil if ret == -2   # Cancelled
    return ret if ret < 0   # No region chosen
    min_x = -1
    min_y = -1
    max_x = -1
    max_y = -1
    occupied_squares.each do |square|
      min_x = square[0] if min_x < 0 || min_x > square[0]
      min_y = square[1] if min_y < 0 || min_y > square[1]
      max_x = square[0] if max_x < 0 || max_x < square[0]
      max_y = square[1] if max_y < 0 || max_y < square[1]
    end
    new_width = max_x - min_x + 1
    new_height = max_y - min_y + 1
    new_pattern = ""
    new_height.times do |j|
      new_width.times do |i|
        if occupied_squares.include?([min_x + i, min_y + j])
          new_pattern += "1"
        else
          new_pattern += "0"
        end
      end
    end
    return ret, min_x, min_y, new_width, new_pattern
  end
end
