#===============================================================================
#
#===============================================================================
class Debug::PBSEditor::Item < Debug::EditorBase
  GAME_DATA    = :Item
  COMMON_FLAGS = ["CannotDeposit"]

  ITEM_LIST_ROWS = 25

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
    initialize_item_list_controls
    initialize_property_controls
  end

  def initialize_item_list_controls
    # List, Add button, Delete button
    add_item_list_controls(:item_list, ITEM_LIST_ROWS)
  end

  def initialize_property_controls
    container = @containers[:properties]
    container.add_labelled_text_box(:item_id, _INTL("ID"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name, _INTL("Name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_name_plural, _INTL("Name plural"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_portion_name, _INTL("Portion name"), "", NAME_TEXT_BOX_WIDTH)
    container.add_labelled_text_box(:item_portion_name_plural, _INTL("Portion name plural"), "", NAME_TEXT_BOX_WIDTH)
    shift_controls_and_labels([:item_portion_name, :item_portion_name_plural],
                              container.width / 2, -container.class::LINE_SPACING * 2)
    container.row_count -= 2
    container.add_labelled_text_box(:item_description, _INTL("Description"), "")
    @pockets = {}
    GameData::BagPocket.each { |pocket| @pockets[pocket.id] = pocket.name }
    container.add_labelled_dropdown_list(:item_pocket, _INTL("Bag pocket"), @pockets, 0, NAME_TEXT_BOX_WIDTH)
    container.add_labelled_checkbox(:item_show_quantity, _INTL("Show Bag quantity?"), false)
    shift_controls_and_labels([:item_show_quantity],
                              container.width / 2, -container.class::LINE_SPACING)
    add_section_line(:properties, false)
    container.add_labelled_fitted_number_text_box(:item_price, _INTL("Buy price"), 0, Settings::MAX_MONEY, 0)
    container.add_labelled_fitted_number_text_box(:item_sell_price, _INTL("Sell price"), 0, Settings::MAX_MONEY, 0)
    container.add_labelled_fitted_number_text_box(:item_bp_price, _INTL("BP price"), 1, Settings::MAX_BATTLE_POINTS, 0)
    shift_controls_and_labels([:item_bp_price],
                              container.width / 2, -container.class::LINE_SPACING * 2)
    add_section_line(:properties, false)
    @kinds = {:None => "---"}
    GameData::Item::ITEM_KINDS.each_pair { |name, id| @kinds[id] = name }
    container.add_labelled_dropdown_list(:item_kind, _INTL("Kind"), @kinds, 0, NAME_TEXT_BOX_WIDTH)
    container.get_control(:item_kind).max_rows = [@kinds.length, 20].min
    @moves = Debug.moves_to_hash
    container.add_labelled_text_box_dropdown_list(:item_move, _INTL("Move taught"), @moves, 0, NAME_TEXT_BOX_WIDTH)
    container.get_control(:item_move).max_rows = [@moves.length, 20].min
    shift_controls_and_labels([:item_move],
                              container.width / 2, -container.class::LINE_SPACING)
    container.row_count -= 1
    @field_uses = {0 => "---"}
    GameData::Item::SCHEMA["FieldUse"][2].each_pair { |key, val| @field_uses[val] = key }
    container.add_labelled_dropdown_list(:item_field_use, _INTL("Field use"), @field_uses, 0, NAME_TEXT_BOX_WIDTH)
    @battle_uses = {0 => "---"}
    GameData::Item::SCHEMA["BattleUse"][2].each_pair { |key, val| @battle_uses[val] = key }
    container.add_labelled_dropdown_list(:item_battle_use, _INTL("Battle use"), @battle_uses, 0, NAME_TEXT_BOX_WIDTH)
    container.add_labelled_checkbox(:item_consumable, _INTL("Consumable?"), false)
    container.add_labelled_fitted_number_text_box(:item_fling_power, _INTL("Fling power"), 0, 9999, 0)
    @types = Debug.types_to_hash
    container.add_labelled_dropdown_list(:item_ng_type, _INTL("Natural Gift"), @types, 0, 100)
    container.get_control(:item_ng_type).max_rows = [@types.length, 20].min
    shift_controls_and_labels([:item_ng_type],
                              container.width / 2, -container.class::LINE_SPACING)
    type_ctrl = container.get_control(:item_ng_type)
    container.add_control_at(:item_ng_power,
                             type_ctrl.x + type_ctrl.width + 4,
                             type_ctrl.y,
                             UIControls::NumberTextBox.new(200, container.class::LINE_SPACING, container.viewport, 0, 9999, 0))
    power_ctrl = container.get_control(:item_ng_power)
    container.add_control_at(:ng_power_label,
                             power_ctrl.x + 77 + 4,
                             power_ctrl.y,
                             UIControls::Label.new(*container.control_size, container.viewport, _INTL("power")))
    add_section_line(:properties, false)
    add_flag_controls(:properties, 4, !COMMON_FLAGS.empty?, COMMON_FLAGS.length.clamp(1, 8))
    add_section_line(:properties, adjustment: 2)
    container.add_labelled_text_box(:pbs_file_suffix, _INTL("PBS file suffix"), "", NAME_TEXT_BOX_WIDTH)
    # Recalculate container's scrollbar
    container.refresh_scrollbar_range
  end

  #-----------------------------------------------------------------------------

  def editor_name
    return _INTL("Item Editor")
  end

  def headers
    return {
      :item_list  => _INTL("Items"),
      :properties => _INTL("Item properties")
    }
  end

  def new_item_to_add(new_item_id)
    ret = super
    ret.instance_eval { @real_name_plural = @real_name + "s" }
    return ret
  end

  #-----------------------------------------------------------------------------

  def load_game_data
    super
    @data.register(GameData.const_get(self.class::GAME_DATA).new({:id => :NEWABILITY})) if @data.empty?
  end

  def set_all_component_values
    container = @containers[:properties]
    container.get_control(:item_id).value                  = @item_id
    container.get_control(:item_name).value                = @item.real_name
    container.get_control(:item_name_plural).value         = @item.real_name_plural
    container.get_control(:item_portion_name).value        = @item.real_portion_name
    container.get_control(:item_portion_name_plural).value = @item.real_portion_name_plural
    container.get_control(:item_pocket).value              = @item.pocket
    container.get_control(:item_kind).value                = @item.kind || :None
    container.get_control(:item_price).value               = @item.price
    container.get_control(:item_sell_price).value          = @item.sell_price
    container.get_control(:item_bp_price).value            = @item.bp_price
    container.get_control(:item_field_use).value           = @item.field_use
    container.get_control(:item_battle_use).value          = @item.battle_use
    container.get_control(:item_fling_power).value         = @item.fling_power
    container.get_control(:item_ng_type).value             = (@item.natural_gift) ? @item.natural_gift[0] : @types.keys.first
    container.get_control(:item_ng_power).value            = (@item.natural_gift) ? @item.natural_gift[1] : 0
    container.get_control(:item_consumable).value          = (@item.consumable.nil?) ? !@item.is_important? : @item.consumable
    container.get_control(:item_show_quantity).value       = @item.show_quantity
    container.get_control(:item_move).value                = @moves[@item.move || :NONE]
    container.get_control(:item_description).value         = @item.real_description || ""
    container.get_control(:pbs_file_suffix).value          = @item.pbs_file_suffix
    container.get_control(:common_flags)&.selected         = @common_flags
    container.get_control(:flags).options                  = @flags
    container.get_control(:flags).selected                 = -1
    container.get_control(:flag).value                     = ""
    enable_and_disable_components_check
  end

  def enable_and_disable_components_check
    container = @containers[:properties]
    # Natural Gift
    container.get_control(:item_ng_type).enabled = (@item.is_berry?)
    container.get_control(:item_ng_power).enabled = (@item.is_berry?)
    # Move-teaching items
    if @item.is_machine?
      container.get_control(:item_move).enable
    else
      container.get_control(:item_move).value = @moves[:NONE]
      apply_changed_property(:item_move)
      container.get_control(:item_move).disable
    end
    # Important items
    if @item.is_important?
      container.get_control(:item_fling_power).value = 0
      apply_changed_property(:item_fling_power)
      container.get_control(:item_fling_power).disable
      container.get_control(:item_ng_type).disable
      container.get_control(:item_ng_power).disable
      if !container.get_control(:item_consumable).disabled?
        container.get_control(:item_consumable).value = (@item.consumable.nil?) ? !@item.is_important? : @item.consumable
        apply_changed_property(:item_consumable)
        container.get_control(:item_consumable).disable
      end
      if container.get_control(:item_show_quantity).disabled?
        container.get_control(:item_show_quantity).value = @item.show_quantity
        apply_changed_property(:item_show_quantity)
        container.get_control(:item_show_quantity).enable
      end
    else
      container.get_control(:item_fling_power).enable
      if container.get_control(:item_consumable).disabled?
        container.get_control(:item_consumable).value = (@item.consumable.nil?) ? !@item.is_important? : @item.consumable
        apply_changed_property(:item_consumable)
        container.get_control(:item_consumable).enable
      end
      if !container.get_control(:item_show_quantity).disabled?
        container.get_control(:item_show_quantity).value = @item.show_quantity
        apply_changed_property(:item_show_quantity)
        container.get_control(:item_show_quantity).disable
      end
    end
  end

  #-----------------------------------------------------------------------------

  def apply_changed_property(property)
    return if apply_changed_item_property(property)
    super   # PBS file suffix, flags, common controls/properties
  end

  def apply_changed_item_property(property)
    container = @containers[:properties]
    case property
    when :item_name_plural
      new_val = get_control(property).value
      @item.instance_eval { @real_name_plural = new_val }
    when :item_portion_name
      new_val = get_control(property).value
      @item.instance_eval { @real_portion_name = (new_val.empty?) ? nil : new_val }
    when :item_portion_name_plural
      new_val = get_control(property).value
      @item.instance_eval { @real_portion_name_plural = (new_val.empty?) ? nil : new_val }
    when :item_pocket
      new_val = get_control(property).value
      @item.instance_eval { @pocket = new_val }
    when :item_kind
      new_val = get_control(property).value
      if new_val != @item.kind
        @item.instance_eval { @kind = (new_val == :None) ? nil : new_val }
        enable_and_disable_components_check
      end
    when :item_price
      new_val = get_control(property).value
      @item.instance_eval do
        @price = new_val
        @sell_price = new_val / Settings::ITEM_SELL_PRICE_DIVISOR
      end
      get_control(:item_sell_price).value = @item.sell_price
    when :item_sell_price
      new_val = get_control(property).value
      @item.instance_eval { @sell_price = new_val }
    when :item_bp_price
      new_val = get_control(property).value
      @item.instance_eval { @bp_price = new_val }
    when :item_field_use
      new_val = get_control(property).value
      @item.instance_eval { @field_use = new_val }
      enable_and_disable_components_check
    when :item_fling_power
      new_val = get_control(property).value
      @item.instance_eval { @fling_power = new_val }
    when :item_ng_type, :item_ng_power
      new_type = get_control(:item_ng_type).value
      new_power = get_control(:item_ng_power).value
      @item.instance_eval { @natural_gift = (new_type == :NONE) ? nil : [new_type, new_power] }
      get_control(:item_ng_type).value  = (@item.natural_gift) ? @item.natural_gift[0] : @types.keys.first
      get_control(:item_ng_power).value = (@item.natural_gift) ? @item.natural_gift[1] : 0
    when :item_consumable
      new_val = get_control(property).value
      @item.instance_eval { @consumable = (new_val) ? nil : new_val }
    when :item_show_quantity
      new_val = get_control(property).value
      @item.instance_eval { @show_quantity = new_val }
    when :item_move
      new_val = get_control(property).value
      new_val = @moves.key(new_val) if @moves.has_value?(new_val)
      new_val = nil if !@moves.has_key?(new_val) || new_val == :NONE
      @item.instance_eval { @move = new_val }
    else
      return false
    end
    return true
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:debug_menu, :edit_pbs_item, {
  "name"        => _INTL("Edit items.txt"),
  "parent"      => :new_pbs_editors_menu,
  "description" => _INTL("Edit the defined items."),
  "effect"      => proc {
    pbBGMStop
    pbSetResizeFactor(1)
    Graphics.resize_screen(Debug::EditorBase::WINDOW_WIDTH, Debug::EditorBase::WINDOW_HEIGHT)
    Graphics.center
    Debug::PBSEditor::Item.new.run
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    pbSetResizeFactor($PokemonSystem.screensize)
    $game_map&.autoplay
  }
})
