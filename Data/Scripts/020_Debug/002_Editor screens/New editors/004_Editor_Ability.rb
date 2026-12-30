#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::Ability < Debug::EditorBase
  GAME_DATA    = :Ability
  COMMON_FLAGS = ["FasterEggHatching"]

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_text_box(:item_id, _INTL("ID"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_description, _INTL("Description"), "")
    add_section_line(:properties)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8))
    add_section_line(:properties, adjustment: 2)
    add_pbs_file_suffix_control(:properties)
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
    container.get_control(:item_id)&.value          = @item_id
    container.get_control(:item_name)&.value        = @item.real_name
    container.get_control(:item_description)&.value = @item.real_description || ""
    container.get_control(:common_flags)&.selected  = @common_flags
    container.get_control(:flags)&.options          = @flags
    container.get_control(:flags)&.selected         = -1
    container.get_control(:flag)&.value             = ""
    container.get_control(:pbs_file_suffix)&.value  = @item.pbs_file_suffix
  end
end
