#===============================================================================
# TODO: Make a UI where you can choose which GameData (PBS file, more or less)
#       to edit.
#===============================================================================
MenuHandlers.add(:debug_menu, :new_pbs_editors_menu, {
  "name"        => _INTL("New PBS file editors..."),
  "parent"      => :main,
  "description" => _INTL("Edit information in the PBS files.")
})

#===============================================================================

#====================
# GameData
#====================
# Type
# Move
# Item                                   has an editor already (remake it)
# BerryPlant
# Species (including forms)              has an editor already (remake it)
# SpeciesMetrics                         has an editor already (remake it)
# ShadowPokemon
# Ribbon
# Encounter                              has an editor already (remake it)
# TrainerType                            has an editor already (remake it)
# Trainer                                has an editor already (remake it)
# Metadata (global)                      has an editor already (remake it)
# PlayerMetadata                         has an editor already (remake it)
# MapMetadata                            has an editor already (remake it)
# DungeonTileset
# DungeonParameters
# PhoneMessage

#====================
# Other data
#====================
# Regional Dexes                         has an editor already (remake it)
# Map connections                        has an editor already (remake it)
