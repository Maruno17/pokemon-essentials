#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::TownMap < Debug::EditorBase
  GAME_DATA               = :TownMap
  REGIONS_LIST_ROWS       = 8
  GAME_SWITCHES_LIST_ROWS = 8
  COMMON_FLAGS            = []

  ITEM_LIST_CONTAINER_X              = 0
  ITEM_LIST_CONTAINER_Y              = MENU_BAR_Y + MENU_BAR_HEIGHT
  ITEM_LIST_CONTAINER_WIDTH          = 210
  ITEM_LIST_CONTAINER_HEIGHT         = UIControls::ListedContainer::HEADER_HEIGHT +               # Header
                                       (REGIONS_LIST_ROWS * ROW_HEIGHT) + LIST_HEIGHT_PADDING +   # List box
                                       ELEMENT_SPACING + MEDIUM_BUTTON_HEIGHT + EDGE_BUFFER +     # Buttons
                                       (CONTAINER_BORDER * 2)                                     # Border
  DISPLAY_OPTIONS_CONTAINER_X        = ITEM_LIST_CONTAINER_X
  DISPLAY_OPTIONS_CONTAINER_Y        = ITEM_LIST_CONTAINER_Y + ITEM_LIST_CONTAINER_HEIGHT
  DISPLAY_OPTIONS_CONTAINER_WIDTH    = ITEM_LIST_CONTAINER_WIDTH
  DISPLAY_OPTIONS_CONTAINER_HEIGHT   = -1   # All remaining height
  MAP_X                              = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH + CONTAINER_BORDER
  MAP_Y                              = ITEM_LIST_CONTAINER_Y + CONTAINER_BORDER
  MAP_WIDTH                          = UI::TownMapVisuals::MAP_SIZE[0]
  MAP_HEIGHT                         = UI::TownMapVisuals::MAP_SIZE[1]
  MAP_CONTAINER_X                    = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH
  MAP_CONTAINER_Y                    = ITEM_LIST_CONTAINER_Y
  MAP_CONTAINER_WIDTH                = MAP_WIDTH + (EDGE_BUFFER * 2) + 1 + SCROLLBAR_THICKNESS + (CONTAINER_BORDER * 2)
  MAP_CONTAINER_HEIGHT               = MAP_HEIGHT + (EDGE_BUFFER * 2) + 1 + SCROLLBAR_THICKNESS + (CONTAINER_BORDER * 2)
  REGION_PROPERTIES_CONTAINER_X      = MAP_CONTAINER_X + MAP_CONTAINER_WIDTH
  REGION_PROPERTIES_CONTAINER_Y      = ITEM_LIST_CONTAINER_Y
  REGION_PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  REGION_PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height
  POINT_PROPERTIES_CONTAINER_X       = MAP_CONTAINER_X
  POINT_PROPERTIES_CONTAINER_Y       = MAP_CONTAINER_Y + MAP_CONTAINER_HEIGHT
  POINT_PROPERTIES_CONTAINER_WIDTH   = MAP_CONTAINER_WIDTH
  POINT_PROPERTIES_CONTAINER_HEIGHT  = -1   # All remaining height

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  CONTAINER_AREAS = {
    :item_list       => [ITEM_LIST_CONTAINER_X, ITEM_LIST_CONTAINER_Y, ITEM_LIST_CONTAINER_WIDTH, ITEM_LIST_CONTAINER_HEIGHT],
    :display_options => [DISPLAY_OPTIONS_CONTAINER_X, DISPLAY_OPTIONS_CONTAINER_Y, DISPLAY_OPTIONS_CONTAINER_WIDTH, DISPLAY_OPTIONS_CONTAINER_HEIGHT],
    :map             => [MAP_CONTAINER_X, MAP_CONTAINER_Y, MAP_CONTAINER_WIDTH, MAP_CONTAINER_HEIGHT]
  }
  SCROLLABLE_CONTAINER_AREAS = {
    :region_properties => [REGION_PROPERTIES_CONTAINER_X, REGION_PROPERTIES_CONTAINER_Y, REGION_PROPERTIES_CONTAINER_WIDTH, REGION_PROPERTIES_CONTAINER_HEIGHT],
    :point_properties  => [POINT_PROPERTIES_CONTAINER_X, POINT_PROPERTIES_CONTAINER_Y, POINT_PROPERTIES_CONTAINER_WIDTH, POINT_PROPERTIES_CONTAINER_HEIGHT]
  }
  CONTAINER_LABEL_WIDTHS = {
    :point_properties  => 135,
    :region_properties => 105
  }

  MAP_FOLDER         = "Graphics/UI/Town Map/"
  GRAPHICS_BLACKLIST = [/^bg/, "cursor", /^details_marking_bg/, /^details_panel/,
                        "icon_fly", "icon_marking", "map_markings", /^marking_bg/,
                        "marking_cursor", /^pin_/, /^player_/]

  def initialize_parameters
    super
    determine_used_game_switches
    # TODO: Turn these into @sub_item and @sub_item_id?
    @coordinate     = nil
    @selected_point = nil
  end

  def initialize_viewports
    super
    @map_viewport = Viewport.new(MAP_X, MAP_Y, MAP_WIDTH, MAP_HEIGHT)
    @map_viewport.z = @viewport.z + 1
    @viewports.push(@map_viewport)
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

  def initialize_overlay
    @sprites[:map_extras_overlay] = BitmapSprite.new(WINDOW_WIDTH, WINDOW_HEIGHT, @map_viewport)
    @sprites[:map_extras_overlay].z = 1
    @sprites[:map_grid_overlay] = BitmapSprite.new(WINDOW_WIDTH, WINDOW_HEIGHT, @map_viewport)
    @sprites[:map_grid_overlay].z = 100
  end

  def initialize_sprites
    @sprites[:map] = IconSprite.new(0, 0, @map_viewport)
    @sprites[:selected_point] = Sprite.new(@map_viewport)
    @sprites[:selected_point].bitmap = @bitmaps[:selected_point]
    @sprites[:selected_point].ox = @sprites[:selected_point].bitmap.width / 2
    @sprites[:selected_point].oy = @sprites[:selected_point].bitmap.height / 2
    @sprites[:selected_point].z = 10
    @sprites[:selected_point].visible = false
  end

  def initialize_controls
    super   # Menu bar
    initialize_regions_list_controls
    initialize_display_options
    initialize_map_controls
    initialize_region_property_controls
    initialize_point_controls
  end

  def initialize_regions_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, REGIONS_LIST_ROWS, :basic, false)
  end

  def initialize_display_options
    container = @containers[:display_options]
    # Game Switches list
    switches_list_width = container.width - (EDGE_SPACING * 2)
    switches_list_height = (GAME_SWITCHES_LIST_ROWS * ROW_HEIGHT) + LIST_HEIGHT_PADDING
    list = UIControls::CheckboxList.new(switches_list_width, switches_list_height, container.viewport, [], ROW_HEIGHT)
    container.add_control_at(:game_switches, EDGE_BUFFER, 0, list)
    # All and None buttons
    button_width = (switches_list_width - ELEMENT_SPACING) / 2
    [
      [:all_switches, _INTL("Select all")],
      [:no_switches, _INTL("Select none")]
    ].each_with_index do |button, i|
      btn = UIControls::Button.new(button_width, MEDIUM_BUTTON_HEIGHT, container.viewport, button[1])
      container.add_control_at(
        button[0],
        EDGE_BUFFER + (i * (button_width + ELEMENT_SPACING)),
        switches_list_height + ELEMENT_SPACING,
        btn
      )
    end
  end

  def initialize_map_controls
    # Clickable area over map
    @containers[:map].add_control_at(:map_control, 0, 0,
                                     UIControls::ClickableArea.new(MAP_WIDTH, MAP_HEIGHT, @containers[:map].viewport, false))
    @containers[:map].get_control(:map_control).changed_upon_click = true
    # Vertical scrollbar
    @containers[:map].add_control_at(:v_scrollbar, MAP_WIDTH + (EDGE_BUFFER * 2) + 1, 0,
                                     UIControls::Scrollbar.new(MAP_HEIGHT, @containers[:map].viewport, :vertical))
    # Horizontal scrollbar
    @containers[:map].add_control_at(:h_scrollbar, 0, MAP_HEIGHT + (EDGE_BUFFER * 2) + 1,
                                     UIControls::Scrollbar.new(MAP_WIDTH, @containers[:map].viewport, :horizontal))
  end

  def initialize_region_property_controls
    container = @containers[:region_properties]
    container.add_labelled_fitted_number_text_box(:item_id, _INTL("ID"), 0, 999, 0)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_label_with_button(:filename, _INTL("Filename"), "", _INTL("Edit"))
    [
      [:margins_x, :margins_y, _INTL("Margins"), "×", _INTL("pixels"), 0, 999],
      [:point_size_x, :point_size_y, _INTL("Point size"), "×", _INTL("pixels"), 2, 999],
      [:size_x, :size_y, _INTL("Map size"), "×", _INTL("points"), 2, 999]
    ].each do |property|
      container.add_labelled_2D_number_text_boxes(*property)
    end
    add_section_line(:region_properties)
    add_flag_controls(:region_properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8))
    add_section_line(:region_properties, adjustment: 2)
    add_pbs_file_suffix_control(:region_properties)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  def initialize_point_controls
    container = @containers[:point_properties]
    container.add_labelled_2D_number_text_boxes(:position_x, :position_y, _INTL("Position"), ",", nil, 0, 999)
    container.add_labelled_text_box(:point_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:point_description, _INTL("Description"), "")
    container.add_labelled_label_with_button(:point_filename, _INTL("Image filename"), "", _INTL("Edit"))
    container.add_labelled_fitted_number_text_box(:point_switch, _INTL("Game Switch"), 0, 999, 0)
    # Fly section
    container.add_underlined_label(:point_fly_section_label, _INTL("Using Fly"))
    container.add_labelled_label_with_button(:point_fly_destination, _INTL("Fly destination"), "", _INTL("Edit"))
    container.add_labelled_checkbox(:point_hide_fly_icon, _INTL("Hide Fly icon?"), false)
    container.add_labelled_2D_number_text_boxes(
      :point_fly_icon_offset_x, :point_fly_icon_offset_y,
      _INTL("Fly icon offset"), "×", _INTL("pixels"), 0, 999
    )
    # Delete point button
    container.increment_row_count   # Empty row
    container.add_button(:delete_point, _INTL("Delete point"), MEDIUM_BUTTON_WIDTH, MEDIUM_BUTTON_HEIGHT)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Town Map Editor")
  end

  def headers
    return {
      :item_list         => _INTL("Regions"),
      :display_options   => _INTL("Game Switches"),
      :region_properties => _INTL("Region properties"),
      :point_properties  => _INTL("Point properties")
    }
  end

  def item_name_for_item_list(item, number)
    return "[#{item.id}] #{item.real_name}"
  end

  def determine_used_game_switches
    @game_switches = []
    Settings::REGION_MAP_EXTRAS.each do |graphic|
      next if graphic[0] != @item_id
      next if graphic[1] <= 0
      next if @game_switches.any? { |val| val[0] == graphic[1] }
      switch_name = $data_system.switches[graphic[1]]
      @game_switches.push([graphic[1], "#{graphic[1]}: #{switch_name}"])
    end
    @game_switches.sort! { |a, b| a[0] <=> b[0] }
  end

  # Creates point data at @coordinate if it doesn't exist.
  def ensure_point_data
    return if @selected_point
    @selected_point = {:position => @coordinate.clone, :real_name => ""}
    @item.points.push(@selected_point)
    refresh_map_points
  end

  # Checks point data at @coordinate and deletes it if it's empty.
  def ensure_no_point_data
    return if @selected_point.nil?
    return if (@selected_point[:real_name] && @selected_point[:real_name] != "") ||
              (@selected_point[:real_description] && @selected_point[:real_description] != "") ||
              (@selected_point[:image] && @selected_point[:image] != "") ||
              (@selected_point[:switch] && @selected_point[:switch] != 0) ||
              @selected_point[:fly_spot] ||
              @selected_point[:hide_fly_icon] ||
              (@selected_point[:fly_icon_offset] && @selected_point[:fly_icon_offset] != [0, 0])
    @item.points.delete_if { |point| point[:position] == @coordinate }
    refresh_map_points
    set_coordinate(*@coordinate, true)
  end

  # Ensures the grid where the cursor can go never extends outside of the
  # region's graphic.
  def clamp_size_property
    margins = @item.margins
    point_size = @item.point_size
    max_width = (@sprites[:map].width - (margins[0] * 2)) / point_size[0]
    max_height = (@sprites[:map].height - (margins[1] * 2)) / point_size[1]
    return if @item.size[0] <= max_width && @item.size[1] <= max_height
    return if max_width < 2 || max_height < 2   # Avoids an error with clamp
    @item.instance_variable_set(:@size, [@item.size[0].clamp(2, max_width), @item.size[1].clamp(2, max_height)])
    @containers[:region_properties].get_control(:size_x).value = @item.size[0]
    @containers[:region_properties].get_control(:size_y).value = @item.size[1]
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data[0] = GameData.const_get(self.class::GAME_DATA).new({:id => 0}) if @data.empty?
  end

  def set_item(new_item)
    return if @item_id == new_item
    @item_id = new_item
    @item = @data[@item_id]   # An instance of GameData::Whatever
    set_coordinate(nil, nil)
    calculate_local_flags_from_data
    set_all_component_values
    refresh
  end

  def set_coordinate(new_x, new_y, force_set = false)
    return if @coordinate && @coordinate == [new_x, new_y] && !force_set
    if new_x.nil? || new_y.nil?
      @coordinate = nil
      @selected_point = nil
    else
      @coordinate = [new_x, new_y]
      @selected_point = @item.points.select { |point| point[:position] == @coordinate }&.first
    end
    set_point_component_values
    @sprites[:selected_point].visible = !@coordinate.nil?
    if @coordinate
      @sprites[:selected_point].x = @item.margins[0] + (@coordinate[0] * @item.point_size[0]) + (@item.point_size[0] / 2)
      @sprites[:selected_point].y = @item.margins[1] + (@coordinate[1] * @item.point_size[1]) + (@item.point_size[1] / 2)
    end
  end

  def set_all_component_values
    determine_used_game_switches
    set_display_component_values
    set_region_component_values
    set_point_component_values
  end

  def set_display_component_values
    @containers[:display_options].get_control(:game_switches).options = @game_switches
    @containers[:display_options].get_control(:game_switches).select_all
  end

  # NOTE: Places that call this method later call refresh, so no need to refresh
  #       now.
  def set_region_component_values
    container = @containers[:region_properties]
    container.get_control(:item_id).value          = @item_id
    container.get_control(:item_name).value        = @item.real_name
    container.get_control(:filename).text          = @item.filename || ""
    container.get_control(:margins_x).value        = @item.margins[0]
    container.get_control(:margins_y).value        = @item.margins[1]
    container.get_control(:point_size_x).value     = @item.point_size[0]
    container.get_control(:point_size_y).value     = @item.point_size[1]
    container.get_control(:size_x).value           = @item.size[0]
    container.get_control(:size_y).value           = @item.size[1]
    container.get_control(:pbs_file_suffix).value  = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected = @common_flags
    container.get_control(:flags).options          = @flags
    container.get_control(:flags).selected         = -1
    container.get_control(:flag).value             = ""
  end

  def set_point_component_values
    container = @containers[:point_properties]
    container.controls.each_value do |ctrl|
      (@coordinate) ? ctrl.enable : ctrl.disable
    end
    if @selected_point.nil?
      container.get_control(:position_x).value              = (@coordinate) ? @coordinate[0] : 0
      container.get_control(:position_y).value              = (@coordinate) ? @coordinate[1] : 0
      container.get_control(:point_name).value              = ""
      container.get_control(:point_description).value       = ""
      container.get_control(:point_filename).value          = ""
      container.get_control(:point_switch).value            = 0
      container.get_control(:point_fly_destination).value   = ""
      container.get_control(:point_hide_fly_icon).value     = false
      container.get_control(:point_fly_icon_offset_x).value = 0
      container.get_control(:point_fly_icon_offset_y).value = 0
      return
    end
    container.get_control(:position_x).value              = @coordinate[0]
    container.get_control(:position_y).value              = @coordinate[1]
    container.get_control(:point_name).value              = @selected_point[:real_name]
    container.get_control(:point_description).value       = @selected_point[:real_description]
    container.get_control(:point_filename).text           = @selected_point[:image]
    container.get_control(:point_switch).value            = @selected_point[:switch]
    set_point_fly_spot_text
    container.get_control(:point_hide_fly_icon).value     = @selected_point[:hide_fly_icon]
    container.get_control(:point_fly_icon_offset_x).value = (@selected_point[:fly_icon_offset]) ? @selected_point[:fly_icon_offset][0] : 0
    container.get_control(:point_fly_icon_offset_y).value = (@selected_point[:fly_icon_offset]) ? @selected_point[:fly_icon_offset][1] : 0
  end

  def set_point_fly_spot_text
    if @selected_point.nil?
      @containers[:point_properties].get_control(:point_fly_destination).text = ""
      return
    end
    spot = @selected_point[:fly_spot]
    fly_spot_text = ""
    if spot
      map_infos = pbLoadMapInfos
      map_name = map_infos[spot[0]].name
      fly_spot_text = sprintf("%03d: %s (%d,%d)", spot[0], map_name, spot[1], spot[2])
    end
    @containers[:point_properties].get_control(:point_fly_destination).text = fly_spot_text
  end

  #-----------------------------------------------------------------------------

  def draw_background
    super
    bg_color = get_color_of(:background)
    contrast_color = get_color_of(:line)
    middle_color = get_color_of(:gray_background)
    # Lines separating scrollbars from map
    [
      [@containers[:map].x + MAP_WIDTH + EDGE_BUFFER, @containers[:map].y - EDGE_BUFFER,
       1, @containers[:map].height + (EDGE_BUFFER * 2)],
      [@containers[:map].x - EDGE_BUFFER, @containers[:map].y + MAP_HEIGHT + EDGE_BUFFER,
       @containers[:map].width + (EDGE_BUFFER * 2), 1]
    ].each do |rect|
      @sprites[:background].bitmap.fill_rect(*rect, contrast_color)
    end
    # Fill unused area where the two map scrollbars meet
    rect = [
      @containers[:map].x + @containers[:map].width - SCROLLBAR_THICKNESS + 1,
      @containers[:map].y + @containers[:map].height - SCROLLBAR_THICKNESS + 1,
      SCROLLBAR_THICKNESS - 2, SCROLLBAR_THICKNESS - 2
    ]
    @sprites[:background].bitmap.fill_rect(*rect, middle_color)
    @sprites[:background].bitmap.border_rect(*rect, 1, contrast_color)
  end

  #-----------------------------------------------------------------------------

  def refresh
    super
    refresh_map_filename
  end

  def refresh_map_filename
    if @item.filename
      @sprites[:map].visible = true
      @sprites[:map].setBitmap(MAP_FOLDER + @item.filename)
    else
      @sprites[:map].visible = false
    end
    @containers[:region_properties].get_control(:filename).text = @item.filename
    clamp_size_property
    @containers[:map].get_control(:v_scrollbar).range = [@sprites[:map].height || 1, 1].max
    @containers[:map].get_control(:v_scrollbar).slider_top = 0
    @containers[:map].get_control(:h_scrollbar).range = [@sprites[:map].width || 1, 1].max
    @containers[:map].get_control(:h_scrollbar).slider_top = 0
    refresh_map_extra_graphics
    refresh_map_grid
    refresh_map_points
  end

  def refresh_map_extra_graphics
    if @sprites[:map].width > @sprites[:map_extras_overlay].width ||
       @sprites[:map].height > @sprites[:map_extras_overlay].height
      @sprites[:map_extras_overlay].dispose
      @sprites[:map_extras_overlay] = BitmapSprite.new(@sprites[:map].width, @sprites[:map].height, @map_viewport)
      @sprites[:map_extras_overlay].z = 1
    end
    switches = @containers[:display_options].get_control(:game_switches).value
    @sprites[:map_extras_overlay].bitmap.clear
    return if !switches
    Settings::REGION_MAP_EXTRAS.each do |graphic|
      next if graphic[0] != @item_id
#      next if !graphic[5] && @mode == :wall_map
      next if graphic[1] <= 0 || !switches[graphic[1]]
      @sprites[:map_extras_overlay].draw_image(
        MAP_FOLDER + graphic[4],
        (graphic[2] * @item.point_size[0]) + @item.margins[0],
        (graphic[3] * @item.point_size[1]) + @item.margins[1]
      )
    end
  end

  def refresh_map_grid
    if @sprites[:map].width > @sprites[:map_grid_overlay].width ||
       @sprites[:map].height > @sprites[:map_grid_overlay].height
      @sprites[:map_grid_overlay].dispose
      @sprites[:map_grid_overlay] = BitmapSprite.new(@sprites[:map].width, @sprites[:map].height, @map_viewport)
      @sprites[:map_grid_overlay].z = 100
    end
    @sprites[:map_grid_overlay].bitmap.clear
    return if @sprites[:map].bitmap.nil? || @sprites[:map].width == 32
    margins = @item.margins
    point_size = @item.point_size
    color = Color.new(0, 0, 0, 48)
    @item.size[0].times do |i|
      @item.size[1].times do |j|
        point_size[0].times do |sq_i|
          2.times do |sq_j|
            x_coord = margins[0] + (i * point_size[0]) + sq_i
            y_coord = margins[1] + (j * point_size[1]) + (sq_j * (point_size[1] - 1))
            next if (x_coord + y_coord).odd?
            @sprites[:map_grid_overlay].bitmap.fill_rect(x_coord, y_coord, 1, 1, color)
          end
        end
        point_size[1].times do |sq_j|
          2.times do |sq_i|
            x_coord = margins[0] + (i * point_size[0]) + (sq_i * (point_size[0] - 1))
            y_coord = margins[1] + (j * point_size[1]) + sq_j
            next if (x_coord + y_coord).odd?
            @sprites[:map_grid_overlay].bitmap.fill_rect(x_coord, y_coord, 1, 1, color)
          end
        end
      end
    end
  end

  def refresh_map_points
    margins = @item.margins
    point_size = @item.point_size
    # Go through all sprites and reposition them/delete any that don't
    # correspond to an entry in @item.points
    @sprites.each_pair do |key, sprite|
      next if !sprite || sprite.disposed?
      next if !key.to_s[/^point_(\d+)_(\d+)$/]
      point_x = $~[1].to_i
      point_y = $~[2].to_i
      if @item.points.any? { |point| point[:position] == [point_x, point_y] }
        sprite.x = margins[0] + (point_x * point_size[0]) + (point_size[0] / 2)
        sprite.y = margins[1] + (point_y * point_size[1]) + (point_size[1] / 2)
      else
        sprite.dispose
        @sprites[key] = nil
      end
    end
    # Go through all @item.points and create any missing sprites
    @item.points.each do |point|
      key = :"point_#{point[:position][0]}_#{point[:position][1]}"
      next if @sprites[key] && !@sprites[key].disposed?
      spr = Sprite.new(@map_viewport)
      spr.bitmap = @bitmaps[:point]
      spr.ox = spr.bitmap.width / 2
      spr.oy = spr.bitmap.height / 2
      spr.x = margins[0] + (point[:position][0] * point_size[0]) + (point_size[0] / 2)
      spr.y = margins[1] + (point[:position][1] * point_size[1]) + (point_size[1] / 2)
      spr.z = 2
      @sprites[key] = spr
    end
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_display_property(property)
    return if apply_changed_region_property(property)
    return if apply_changed_map_control_property(property)
    return if apply_changed_point_property(property)
    super   # PBS file suffix, flags, common controls/properties
  end

  def apply_changed_display_property(property)
    case property
    when :game_switches
      refresh_map_extra_graphics
    when :all_switches
      @containers[:display_options].get_control(:game_switches).select_all
      refresh_map_extra_graphics
    when :no_switches
      @containers[:display_options].get_control(:game_switches).deselect_all
      refresh_map_extra_graphics
    else
      return false
    end
    return true
  end

  def apply_changed_region_property(property)
    container = @containers[:region_properties]
    case property
    when :filename_button
      new_val = choose_graphic_file(MAP_FOLDER, @item.filename, GRAPHICS_BLACKLIST) || ""
      if new_val != @item.filename
        @item.instance_variable_set(:@filename, new_val)
        refresh_map_filename
      end
    when :margins_x, :margins_y
      new_val_x = container.get_control(:margins_x).value
      new_val_y = container.get_control(:margins_y).value
      if new_val_x != @item.margins[0] || new_val_y != @item.margins[1]
        @item.instance_variable_set(:@margins, [new_val_x, new_val_y])
        clamp_size_property
        refresh_map_extra_graphics
        refresh_map_grid
        refresh_map_points
      end
    when :point_size_x, :point_size_y
      new_val_x = container.get_control(:point_size_x).value
      new_val_y = container.get_control(:point_size_y).value
      if new_val_x != @item.point_size[0] || new_val_y != @item.point_size[1]
        @item.instance_variable_set(:@point_size, [new_val_x, new_val_y])
        clamp_size_property
        refresh_map_extra_graphics
        refresh_map_grid
        refresh_map_points
      end
    when :size_x, :size_y
      new_val_x = container.get_control(:size_x).value
      new_val_y = container.get_control(:size_y).value
      if new_val_x != @item.size[0] || new_val_y != @item.size[1]
        @item.instance_variable_set(:@size, [new_val_x, new_val_y])
        clamp_size_property
        refresh_map_grid
        refresh_map_points
      end
    else
      return false
    end
    return true
  end

  def apply_changed_map_control_property(property)
    case property
    when :map_control
      map_pos = @containers[:map].get_control(:map_control).mouse_pos
      if map_pos && map_pos[0]
        new_coordinate_x = (map_pos[0] + @map_viewport.ox - @item.margins[0]) / @item.point_size[0]
        new_coordinate_y = (map_pos[1] + @map_viewport.oy - @item.margins[1]) / @item.point_size[1]
        if new_coordinate_x >= 0 && new_coordinate_x < @item.size[0] &&
           new_coordinate_y >= 0 && new_coordinate_y < @item.size[1]
          set_coordinate(new_coordinate_x, new_coordinate_y)
        else
          set_coordinate(nil, nil)
        end
      end
    else
      return false
    end
    return true
  end

  def apply_changed_point_property(property)
    return false if @coordinate.nil?
    container = @containers[:point_properties]
    case property
    when :position_x, :position_y
      new_x = container.get_control(:position_x).value
      new_y = container.get_control(:position_y).value
      if @item.points.any? { |point| point[:position] == [new_x, new_y] }
        if @selected_point
          pbPlayBuzzerSE
          container.get_control(:position_x).value = @coordinate[0]
          container.get_control(:position_y).value = @coordinate[1]
        else
          set_coordinate(new_x, new_y)
        end
      else
        if @selected_point
          @selected_point[:position] = [new_x, new_y]
          refresh_map_points
        end
        set_coordinate(new_x, new_y, true)
      end
    when :point_name
      ensure_point_data
      @selected_point[:real_name] = container.get_control(property).value
    when :point_description
      ensure_point_data
      @selected_point[:real_description] = container.get_control(property).value
    when :point_filename_button
      new_val = choose_graphic_file(MAP_FOLDER, @selected_point[:image], GRAPHICS_BLACKLIST) || ""
      if new_val != @selected_point[:image]
        @selected_point[:image] = new_val
        container.get_control(:point_filename).text = new_val
      end
    when :point_switch
      ensure_point_data
      @selected_point[:switch] = container.get_control(property).value
    when :point_fly_destination_button
      ensure_point_data
      fly_spot = @selected_point[:fly_spot] || [0, 0, 0]
      new_fly_spot = choose_map_location(*fly_spot, true)
      if new_fly_spot != fly_spot
        @selected_point[:fly_spot] = (new_fly_spot == [0, 0, 0]) ? nil : new_fly_spot
        set_point_fly_spot_text
      end
    when :point_hide_fly_icon
      ensure_point_data
      @selected_point[:hide_fly_icon] = container.get_control(property).value
    when :point_fly_icon_offset_x, :point_fly_icon_offset_y
      ensure_point_data
      @selected_point[:fly_icon_offset] = [container.get_control(:point_fly_icon_offset_x).value,
                                           container.get_control(:point_fly_icon_offset_y).value]
    when :delete_point
      @item.points.delete_if { |point| point[:position] == @coordinate }
      refresh_map_points
      set_coordinate(*@coordinate, true)
    else
      ensure_no_point_data
      return false
    end
    ensure_no_point_data
    return true
  end

  #-----------------------------------------------------------------------------

  def update_input
    super
    # Scroll map with mouse wheel
    return if !@containers[:map].get_control(:map_control).mouse_in_control?
    wheel_v = Input.scroll_v
    return if wheel_v == 0
    if wheel_v > 0   # Scroll up
      if Input.pressex?(:LSHIFT) || Input.pressex?(:RSHIFT) || !@containers[:map].get_control(:v_scrollbar).can_scroll?
        @containers[:map].get_control(:h_scrollbar).slider_top -= UIControls::Scrollbar::SCROLL_DISTANCE
      else
        @containers[:map].get_control(:v_scrollbar).slider_top -= UIControls::Scrollbar::SCROLL_DISTANCE
      end
    elsif wheel_v < 0   # Scroll down
      if Input.pressex?(:LSHIFT) || Input.pressex?(:RSHIFT) || !@containers[:map].get_control(:v_scrollbar).can_scroll?
        @containers[:map].get_control(:h_scrollbar).slider_top += UIControls::Scrollbar::SCROLL_DISTANCE
      else
        @containers[:map].get_control(:v_scrollbar).slider_top += UIControls::Scrollbar::SCROLL_DISTANCE
      end
    end
  end

  def update
    super
    @map_viewport.oy = @containers[:map].get_control(:v_scrollbar).position
    @map_viewport.ox = @containers[:map].get_control(:h_scrollbar).position
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:debug_menu, :edit_pbs_town_map, {
  "name"        => _INTL("Edit town_map.txt"),
  "parent"      => :new_pbs_editors_menu,
  "description" => _INTL("Edit the contents of the Town Maps."),
  "effect"      => proc {
    pbBGMStop
    pbSetResizeFactor(1)
    Graphics.resize_screen(Debug::EditorBase::WINDOW_WIDTH, Debug::EditorBase::WINDOW_HEIGHT)
    Graphics.center
    Debug::PBSEditor::TownMap.new.run
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    pbSetResizeFactor($PokemonSystem.screensize)
    $game_map&.autoplay
  }
})
