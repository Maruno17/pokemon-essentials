#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::Move < Debug::EditorBase
  GAME_DATA    = :Move
  COMMON_FLAGS = ["Contact", "ThawsUser", "HighCriticalHitRate",
                  "TramplesMinimize", "CanProtect", "CanMirrorMove",
                  "CannotMetronome"]

  MOVE_LIST_ROWS = 25

  MOVE_LIST_CONTAINER_X      = 0
  MOVE_LIST_CONTAINER_Y      = MENU_BAR_Y + MENU_BAR_HEIGHT
  MOVE_LIST_CONTAINER_WIDTH  = 210
  MOVE_LIST_CONTAINER_HEIGHT = -1   # All remaining height

  PROPERTIES_CONTAINER_X      = MOVE_LIST_CONTAINER_X + MOVE_LIST_CONTAINER_WIDTH
  PROPERTIES_CONTAINER_Y      = MOVE_LIST_CONTAINER_Y
  PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  #       That thickness is deducted from the values as appropriate when
  #       creating the containers.
  CONTAINER_AREAS = {
    :item_list => [MOVE_LIST_CONTAINER_X, MOVE_LIST_CONTAINER_Y, MOVE_LIST_CONTAINER_WIDTH, MOVE_LIST_CONTAINER_HEIGHT]
  }
  SCROLLABLE_CONTAINER_AREAS = {
    :properties => [PROPERTIES_CONTAINER_X, PROPERTIES_CONTAINER_Y, PROPERTIES_CONTAINER_WIDTH, PROPERTIES_CONTAINER_HEIGHT]
  }
  CONTAINER_LABEL_WIDTHS = {
    :properties => 135,
  }

  def initialize_controls
    super   # Menu bar
    initialize_move_list_controls
    initialize_property_controls
  end

  def initialize_move_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, MOVE_LIST_ROWS)
  end

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_text_box(:item_id, _INTL("ID"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_description, _INTL("Description"), "")
    add_section_line(:properties)
    @types = Debug.types_to_hash
    container.add_labelled_dropdown_list(:move_type, _INTL("Type"), @types, 0, HALF_NAME_TEXT_BOX_WIDTH)
    container.get_control(:move_type).max_rows = [@types.length, 20].min
    @categories = [_INTL("Physical"), _INTL("Special"), _INTL("Status")]   # Translatable
    container.add_labelled_dropdown_list(:move_category, _INTL("Damage category"), @categories, 0, HALF_NAME_TEXT_BOX_WIDTH)
    container.get_control(:move_category).max_rows = [@categories.length, 20].min
    shift_controls_and_labels([:move_category],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    container.add_labelled_fitted_number_text_box(:move_power, _INTL("Power"), 0, 9999, 10)
    container.add_labelled_fitted_number_text_box(:move_accuracy, _INTL("Accuracy"), 0, 100, 100)
    shift_controls_and_labels([:move_accuracy],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    container.add_labelled_fitted_number_text_box(:move_pp, _INTL("Total PP"), 0, 100, 0)
    container.add_labelled_fitted_number_text_box(:move_priority, _INTL("Priority"), -9, 9, 0)
    shift_controls_and_labels([:move_priority],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    @targets = Debug.targets_to_hash
    container.add_labelled_dropdown_list(:move_target, _INTL("Target(s)"), @targets, 0, NAME_TEXT_BOX_WIDTH)
    container.get_control(:move_target).max_rows = [@targets.length, 20].min
    @kinds = {:None => "---"}
    GameData::Move::MOVE_KINDS.each_pair { |name, id| @kinds[id] = name }
    container.add_labelled_dropdown_list(:move_kind1, _INTL("Kind"), @kinds, :None, HALF_NAME_TEXT_BOX_WIDTH)
    container.get_control(:move_kind1).max_rows = [@kinds.length, 20].min
    container.add_control_at(:move_kind2,
                             get_control(:move_kind1).x + get_control(:move_kind1).width + 4,
                             get_control(:move_kind1).y,
                             UIControls::DropdownList.new(HALF_NAME_TEXT_BOX_WIDTH, container.class::LINE_SPACING, container.viewport, @kinds, :None))
    container.get_control(:move_kind2).max_rows = [@kinds.length, 20].min
    @function_codes = Debug.move_function_codes
    container.add_labelled_text_box_dropdown_list(:move_function_code, _INTL("Function code"), @function_codes, "None")
    container.get_control(:move_function_code).max_rows = [@function_codes.length, 20].min
    container.add_labelled_fitted_number_text_box(:move_effect_chance, _INTL("Effect chance"), 0, 101, 0)
    add_section_line(:properties)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8), true)
    add_section_line(:properties, adjustment: 2)
    container.add_labelled_text_box(:pbs_file_suffix, _INTL("PBS file suffix"), "", NAME_TEXT_BOX_WIDTH)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Move Editor")
  end

  def headers
    return {
      :item_list  => _INTL("Moves"),
      :properties => _INTL("Move properties")
    }
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data.register(GameData.const_get(self.class::GAME_DATA).new({:id => :NEWMOVE})) if @data.empty?
  end

  def set_all_component_values
    container = @containers[:properties]
    container.get_control(:item_id).value            = @item_id
    container.get_control(:item_name).value          = @item.real_name
    container.get_control(:item_description).value   = @item.real_description || ""
    container.get_control(:move_type).value          = @item.type
    container.get_control(:move_category).value      = @item.category
    container.get_control(:move_power).value         = @item.power
    container.get_control(:move_accuracy).value      = @item.accuracy
    container.get_control(:move_pp).value            = @item.total_pp
    container.get_control(:move_priority).value      = @item.priority
    container.get_control(:move_target).value        = @item.target
    container.get_control(:move_kind1).value         = (@item.kind) ? @item.kind[0] || :None : :None
    container.get_control(:move_kind2).value         = (@item.kind) ? @item.kind[1] || :None : :None
    container.get_control(:move_function_code).value = @item.function_code
    container.get_control(:move_effect_chance).value = @item.effect_chance
    container.get_control(:pbs_file_suffix).value    = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected   = @common_flags
    container.get_control(:flags).options            = @flags
    container.get_control(:flags).selected           = -1
    container.get_control(:flag).value               = ""
    enable_and_disable_components_check
  end

  def enable_and_disable_components_check
    container = @containers[:properties]
    container.get_control(:move_power).enabled = (@item.damaging?)
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_move_property(property)
    super   # PBS file suffix, flags, common controls/properties
  end

  def apply_changed_move_property(property)
    container = @containers[:properties]
    case property
    when :move_type
      new_val = get_control(property).value
      @item.instance_eval { @type = new_val }
    when :move_category
      new_val = get_control(property).value
      if new_val == 2   # Now status
        @item.instance_eval { @power = 0 }
      elsif @item.category == 2   # Was status, now damaging
        @item.instance_eval { @power = 10 }
      end
      container.get_control(:move_power).value = @item.power
      @item.instance_eval { @category = new_val }
      enable_and_disable_components_check
    when :move_power
      new_val = get_control(property).value
      if new_val == 0   # Now status
        @item.instance_eval { @category = 2 }
      elsif @item.power == 0   # Was status, now damaging
        @item.instance_eval { @category = 0 }
      end
      container.get_control(:move_category).value = @item.category
      @item.instance_eval { @power = new_val }
      enable_and_disable_components_check
    when :move_accuracy
      new_val = get_control(property).value
      @item.instance_eval { @accuracy = new_val }
    when :move_pp
      new_val = get_control(property).value
      @item.instance_eval { @total_pp = new_val }
    when :move_priority
      new_val = get_control(property).value
      @item.instance_eval { @priority = new_val }
    when :move_target
      new_val = get_control(property).value
      @item.instance_eval { @target = new_val }
    when :move_kind1, :move_kind2
      new_val1 = get_control(:move_kind1).value
      new_val2 = get_control(:move_kind2).value
      new_kind = []
      new_kind.push(new_val1) if new_val1 != :None
      new_kind.push(new_val2) if new_val2 != :None
      @item.instance_eval { @kind = new_kind }
      container.get_control(:move_kind1).value = (@item.kind) ? @item.kind[0] || :None : :None
      container.get_control(:move_kind2).value = (@item.kind) ? @item.kind[1] || :None : :None
    when :move_function_code
      new_val = get_control(property).value
      @item.instance_eval { @function_code = new_val }
    when :move_effect_chance
      new_val = get_control(property).value
      @item.instance_eval { @effect_chance = new_val }
    else
      return false
    end
    return true
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:debug_menu, :edit_pbs_move, {
  "name"        => _INTL("Edit moves.txt"),
  "parent"      => :new_pbs_editors_menu,
  "description" => _INTL("Edit the defined moves."),
  "effect"      => proc {
    pbBGMStop
    pbSetResizeFactor(1)
    Graphics.resize_screen(Debug::EditorBase::WINDOW_WIDTH, Debug::EditorBase::WINDOW_HEIGHT)
    Graphics.center
    Debug::PBSEditor::Move.new.run
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    pbSetResizeFactor($PokemonSystem.screensize)
    $game_map&.autoplay
  }
})
