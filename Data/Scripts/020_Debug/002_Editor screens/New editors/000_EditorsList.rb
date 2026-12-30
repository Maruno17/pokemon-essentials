#===============================================================================
# TODO: GameData.
#===============================================================================
##### Easy:
# Metadata (global)

# BerryPlant
# ShadowPokemon
# Ribbon
# DungeonTileset
# DungeonParameters

##### Medium:
# Trainer                trainer list, version list, subcolumn for Pokémon
# Encounter              map list, version list, customisable method list
#                        (because can add "Night", etc. to end of any)
# Type                   data needs to reference itself re: which types exist
# Regional Dexes         not GameData, unsure how to design it just yet
# PlayerMetadata         need a pop-up charset picker window

# PhoneMessage           trainer list (inc. "Default"), version list, message type list

##### Hard:
# Species (inc. forms)   species list, forms list, changing form 0 should
#                        change other forms if not different, invent tabs

##### Atypical design:
# SpeciesMetrics         show mockup battle screen, mouse to move sprites
# Map connections        not GameData, entirely different

#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::Menu < Debug::EditorBase
  CONTAINER_AREAS = {
    :main => [0, MENU_BAR_Y + MENU_BAR_HEIGHT, -1, -1]
  }
  SCROLLABLE_CONTAINER_AREAS = {}

  def initialize_parameters; end   # No data to load
  def initialize_item_list_controls; end   # No list of items

  def initialize_property_controls
    container = @containers[:main]
    controls = [
      [
        [:ability, _INTL("Abilities")],
        [:item, _INTL("Items")],
        [:move, _INTL("Moves")],
        [:type, _INTL("Types")],
        nil,
        [:berry_plant, _INTL("Berry plants")],
        [:phone_messages, _INTL("Phone messages")],
        [:ribbon, _INTL("Ribbons")]
      ],
      [
        [:species, _INTL("Pokémon species")],
        [:species_metrics, _INTL("Pokémon sprite positions")],
        [:shadow_pokemon, _INTL("Shadow Pokémon")],
        [:regional_dexes, _INTL("Regional Pokédex lists")],
        nil,
        [:trainer_type, _INTL("Trainer types")],
        [:trainer, _INTL("Trainers")],
        nil,
        [:metadata, _INTL("Global metadata")],
        [:player_metadata, _INTL("Player metadata")]
      ],
      [
        [:town_map, _INTL("Town Map")],
        [:map_connections, _INTL("Map connections")],
        [:map_metadata, _INTL("Map metadata")],
        [:encounter, _INTL("Wild encounters")],
        nil,
        [:dungeon_parameters, _INTL("Random map generation")],
        [:dungeon_tileset, _INTL("Random map tilesets")]
      ]
    ]
    button_size = [200, 32]
    spacing = [24, 8]
    max_height = controls.map { |col| col.length }.max
    first_pos = [(container.width - (button_size[0] * controls.length) - (spacing[0] * (controls.length - 1))) / 2,
                 (container.height - (button_size[1] * max_height) - (spacing[1] * (max_height - 1))) / 2]
    controls.each_with_index do |column, i|
      column.each_with_index do |control, j|
        next if !control
        container.add_control_at(
          control[0],
          first_pos[0] + (i * (button_size[0] + spacing[0])),
          first_pos[1] + (j * (button_size[1] + spacing[1])),
          UIControls::Button.new(*button_size, container.viewport, control[1])
        )
      end
    end

    # TODO: Remove this code eventually. Disables buttons that don't work yet.
    [:type,
     :berry_plant, :phone_messages, :ribbon,
     :species, :species_metrics, :shadow_pokemon, :regional_dexes,
     :trainer,
     :metadata, :player_metadata,
     :map_connections, :encounter,
     :dungeon_parameters, :dungeon_tileset].each do |id|
      container.get_control(id).disable
    end
  end

  #-----------------------------------------------------------------------------

  def menu_bar_buttons
    return [[:quit, _INTL("Quit")]]   # No need for a Save button
  end

  def editor_name
    return _INTL("PBS Files Editor")
  end

  #-----------------------------------------------------------------------------

  def load_game_data; end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_button_property(property)
    super   # Common controls/properties
  end

  def apply_changed_button_property(property)
    container = @containers[:main]
    case property
    when :ability            then Debug::PBSEditor::Ability.new.run
    when :item               then Debug::PBSEditor::Item.new.run
    when :move               then Debug::PBSEditor::Move.new.run
    when :type               then
    when :berry_plant        then
    when :phone_messages     then
    when :ribbon             then
    when :species            then
    when :species_metrics    then
    when :shadow_pokemon     then
    when :regional_dexes     then
    when :trainer_type       then Debug::PBSEditor::TrainerType.new.run
    when :trainer            then
    when :metadata           then
    when :player_metadata    then
    when :town_map           then Debug::PBSEditor::TownMap.new.run
    when :map_connections    then
    when :map_metadata       then Debug::PBSEditor::MapMetadata.new.run
    when :encounter          then
    when :dungeon_parameters then
    when :dungeon_tileset    then
    when :quit
      @quit = true
      return true
    else
      return false
    end
    return true
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:debug_menu, :edit_pbs_data, {
  "name"        => _INTL("Edit PBS data"),
  "parent"      => :main,
  "description" => _INTL("Edit data defined in the PBS files."),
  "effect"      => proc {
    pbBGMStop
    pbSetResizeFactor(1)
    Graphics.resize_screen(Debug::EditorBase::WINDOW_WIDTH, Debug::EditorBase::WINDOW_HEIGHT)
    Graphics.center
    Debug::PBSEditor::Menu.new.run
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    pbSetResizeFactor($PokemonSystem.screensize)
    $game_map&.autoplay
  }
})
