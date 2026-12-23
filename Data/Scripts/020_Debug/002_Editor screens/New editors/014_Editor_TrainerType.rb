#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::TrainerType < Debug::EditorBase
  GAME_DATA              = :TrainerType
  TRAINER_TYPE_LIST_ROWS = 25
  COMMON_FLAGS           = ["NoName"]
  BASIC_PROPERTY_SETS    = {   # Basic way of setting a changed property
    :tt_gender      => :@gender,
    :tt_skill_level => :@skill_level
  }

  ITEM_LIST_CONTAINER_X       = 0
  ITEM_LIST_CONTAINER_Y       = MENU_BAR_Y + MENU_BAR_HEIGHT
  ITEM_LIST_CONTAINER_WIDTH   = 210
  ITEM_LIST_CONTAINER_HEIGHT  = -1   # All remaining height
  PROPERTIES_CONTAINER_X      = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH
  PROPERTIES_CONTAINER_Y      = ITEM_LIST_CONTAINER_Y
  PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  CONTAINER_AREAS = {
    :item_list => [ITEM_LIST_CONTAINER_X, ITEM_LIST_CONTAINER_Y, ITEM_LIST_CONTAINER_WIDTH, ITEM_LIST_CONTAINER_HEIGHT]
  }
  SCROLLABLE_CONTAINER_AREAS = {
    :properties => [PROPERTIES_CONTAINER_X, PROPERTIES_CONTAINER_Y, PROPERTIES_CONTAINER_WIDTH, PROPERTIES_CONTAINER_HEIGHT]
  }
  CONTAINER_LABEL_WIDTHS = {
    :properties => 135,
  }

  def initialize_controls
    super   # Menu bar
    initialize_trainer_type_list_controls
    initialize_property_controls
  end

  def initialize_trainer_type_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, TRAINER_TYPE_LIST_ROWS)
  end

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_text_box(:item_id, _INTL("ID"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    @genders = {
      0 => _INTL("Male"),
      1 => _INTL("Female"),
      2 => _INTL("Other")
    }
    container.add_labelled_dropdown_list(:tt_gender, _INTL("Gender"), @genders, 0, NAME_TEXT_BOX_WIDTH)
    container.add_labelled_fitted_number_text_box(:tt_base_money, _INTL("Base money"), 0, Settings::MAX_MONEY, 0)
    container.add_labelled_fitted_number_text_box(:tt_skill_level, _INTL("AI skill level"), 0, 1000, 0)
    @poke_balls = Debug.poke_balls_to_hash(true)
    container.add_labelled_dropdown_list(:tt_poke_ball, _INTL("Default Poké Ball"), @poke_balls, :NONE, NAME_TEXT_BOX_WIDTH)
    container.add_labelled_label_with_button(:tt_intro_bgm, _INTL("Pre-battle BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:tt_battle_bgm, _INTL("Battle BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    container.add_labelled_label_with_button(:tt_victory_bgm, _INTL("Victory BGM"), "", _INTL("Edit"), FLAGS_BOX_WIDTH)
    add_section_line(:properties)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8))
    add_section_line(:properties, adjustment: 2)
    add_pbs_file_suffix_control(:properties)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Trainer Type Editor")
  end

  def headers
    return {
      :item_list  => _INTL("Trainer types"),
      :properties => _INTL("Trainer type properties")
    }
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data.register(GameData.const_get(self.class::GAME_DATA).new({:id => :NEWTRAINERTYPE})) if @data.empty?
  end

  def set_all_component_values
    container = @containers[:properties]
    container.get_control(:item_id).value          = @item_id
    container.get_control(:item_name).value        = @item.real_name
    container.get_control(:tt_gender).value        = @item.gender
    container.get_control(:tt_base_money).value    = @item.base_money
    container.get_control(:tt_skill_level).value   = @item.skill_level
    container.get_control(:tt_poke_ball).value     = @item.poke_ball || :NONE
    container.get_control(:tt_intro_bgm).value     = @item.intro_BGM || "---"
    container.get_control(:tt_battle_bgm).value    = @item.battle_BGM || "---"
    container.get_control(:tt_victory_bgm).value   = @item.victory_BGM || "---"
    container.get_control(:pbs_file_suffix).value  = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected = @common_flags
    container.get_control(:flags).options          = @flags
    container.get_control(:flags).selected         = -1
    container.get_control(:flag).value             = ""
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_trainer_type_property(property)
    super   # PBS file suffix, flags, common controls/properties
  end

  def apply_changed_trainer_type_property(property)
    container = @containers[:properties]
    case property
    when :tt_base_money
      change_skill = (@item.skill_level == @item.base_money)
      new_val = get_control(property).value
      @item.instance_variable_set(:@base_money, new_val)
      if change_skill
        @item.instance_variable_set(:@skill_level, new_val)
        container.get_control(:tt_skill_level).value = @item.skill_level
      end
    when :tt_poke_ball
      new_val = get_control(property).value
      @item.instance_variable_set(:@poke_ball, (new_val == :NONE) ? nil : new_val)
    when :tt_intro_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.intro_BGM, [], true) || ""
      @item.instance_variable_set(:@intro_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:tt_intro_bgm).value = @item.intro_BGM || "---"
    when :tt_battle_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.battle_BGM, [], true) || ""
      @item.instance_variable_set(:@battle_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:tt_battle_bgm).value = @item.battle_BGM || "---"
    when :tt_victory_bgm_button
      new_val = choose_audio_file(BGM_FOLDER, @item.victory_BGM, [], true) || ""
      @item.instance_variable_set(:@victory_BGM, (new_val == "") ? nil : new_val)
      container.get_control(:tt_victory_bgm).value = @item.victory_BGM || "---"
    else
      return false
    end
    return true
  end
end
