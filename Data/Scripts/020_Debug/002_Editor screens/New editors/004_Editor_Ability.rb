#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::Ability < Debug::EditorBase
  GAME_DATA    = :Ability
  COMMON_FLAGS = ["FasterEggHatching"]

  ABILITY_LIST_ROWS = 25

  ITEM_LIST_CONTAINER_X      = 0
  ITEM_LIST_CONTAINER_Y      = MENU_BAR_Y + MENU_BAR_HEIGHT
  ITEM_LIST_CONTAINER_WIDTH  = 210
  ITEM_LIST_CONTAINER_HEIGHT = -1   # All remaining height

  PROPERTIES_CONTAINER_X      = ITEM_LIST_CONTAINER_X + ITEM_LIST_CONTAINER_WIDTH
  PROPERTIES_CONTAINER_Y      = ITEM_LIST_CONTAINER_Y
  PROPERTIES_CONTAINER_WIDTH  = -1   # All remaining width
  PROPERTIES_CONTAINER_HEIGHT = -1   # All remaining height

  # NOTE: These coordinates/sizes include the thickness of CONTAINER_BORDER.
  #       That thickness is deducted from the values as appropriate when
  #       creating the containers.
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
    initialize_ability_list_controls
    initialize_property_controls
  end

  def initialize_ability_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, ABILITY_LIST_ROWS)
  end

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_text_box(:item_id, _INTL("ID"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_description, _INTL("Description"), "")
    add_section_line(:properties)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8))
    add_section_line(:properties, adjustment: 2)
    container.add_labelled_text_box(:pbs_file_suffix, _INTL("PBS file suffix"), "", NAME_TEXT_BOX_WIDTH)
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Ability Editor")
  end

  def headers
    return {
      :item_list  => _INTL("Abilities"),
      :properties => _INTL("Ability properties")
    }
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data.register(GameData.const_get(self.class::GAME_DATA).new({:id => :NEWABILITY})) if @data.empty?
  end

  def set_all_component_values
    container = @containers[:properties]
    container.get_control(:item_id).value          = @item_id
    container.get_control(:item_name).value        = @item.real_name
    container.get_control(:item_description).value = @item.real_description || ""
    container.get_control(:pbs_file_suffix).value  = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected = @common_flags
    container.get_control(:flags).options          = @flags
    container.get_control(:flags).selected         = -1
    container.get_control(:flag).value             = ""
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:debug_menu, :edit_pbs_ability, {
  "name"        => _INTL("Edit abilities.txt"),
  "parent"      => :new_pbs_editors_menu,
  "description" => _INTL("Edit the defined Abilities."),
  "effect"      => proc {
    pbBGMStop
    pbSetResizeFactor(1)
    Graphics.resize_screen(Debug::EditorBase::WINDOW_WIDTH, Debug::EditorBase::WINDOW_HEIGHT)
    Graphics.center
    Debug::PBSEditor::Ability.new.run
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    pbSetResizeFactor($PokemonSystem.screensize)
    $game_map&.autoplay
  }
})
