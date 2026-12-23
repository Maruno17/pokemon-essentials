#===============================================================================
# Is an area of the screen, and contains a list of controls. Basically a wrapper
# for a set of controls.
# Often built upon by containers that need more complex layouts, e.g. multiple
# viewports.
#===============================================================================
class UIControls::BaseContainer
  attr_reader :x, :y, :z, :width, :height
  attr_reader :viewport
  attr_reader :visible
  attr_reader :sprites
  attr_reader :controls
  attr_reader :changed_controls

  include UIControls::StyleMixin

  def initialize(x, y, width, height, viewport = nil)
    @x = x || 0
    @y = y || 0
    @z = 0
    @width = width
    @height = height
    @viewport = viewport
    @visible = true
    @captured = nil
    @bitmaps = {}
    @sprites = {}
    @controls = {}
    self.color_scheme = DEFAULT_SCHEME
    initialize_viewport
    initialize_bitmaps
    initialize_background
    initialize_sprites
    initialize_controls
  end

  def initialize_viewport
    return if @viewport
    @viewport = Viewport.new(@x, @y, @width, @height)
    @viewport.z = 99_999
  end

  def initialize_bitmaps; end

  def initialize_background; end

  def initialize_sprites; end

  def initialize_controls; end

  def dispose
    @controls.each_value { |c| c.dispose if c && !c.disposed? }
    @controls.clear
    @sprites.each_value { |s| s.dispose if s && !s.disposed? }
    @sprites.clear
    @bitmaps.each_value { |b| b.dispose if b && !b.disposed? }
    @bitmaps.clear
    @viewport&.dispose
    @disposed = true
  end

  def disposed?
    return !!@disposed
  end

  #-----------------------------------------------------------------------------

  def total_width
    return self.width
  end

  def total_height
    return self.height
  end

  def z=(value)
    return if @z == value
    diff = value - @z
    @z = value
    @sprites.each_value { |s| s.z += diff }
    @controls.each_value { |c| c.z += diff }
  end

  def visible=(value)
    @visible = value
    @sprites.each_value { |s| s.visible = value }
    @controls.each_value { |c| c.visible = value }
    repaint if @visible
  end

  def color_scheme=(value)
    return if @color_scheme == value
    @color_scheme = value
    if @controls
      @controls.each_value { |c| c.color_scheme = value }
      repaint
    end
  end

  #-----------------------------------------------------------------------------

  def add_control_at(id, x, y, control)
    control.x = x
    control.y = y
    control.color_scheme = @color_scheme
    control.set_interactive_rects
    @controls[id] = control
    repaint
  end

  def mouse_pos
    mouse_coords = Mouse.getMousePos
    return nil, nil if !mouse_coords
    ret_x = mouse_coords[0] - (self.viewport&.rect.x || 0) + (self.viewport&.ox || 0) - self.x
    ret_y = mouse_coords[1] - (self.viewport&.rect.y || 0) + (self.viewport&.oy || 0) - self.y
    return ret_x, ret_y
  end

  def mouse_in_container?
    mouse_coords = Mouse.getMousePos
    return false if !mouse_coords
    return false if mouse_coords[0] < (self.viewport&.rect&.x || 0)
    return false if mouse_coords[1] < (self.viewport&.rect&.y || 0)
    return false if mouse_coords[0] >= (self.viewport&.rect&.x || 0) + (self.viewport&.rect&.width || 0)
    return false if mouse_coords[1] >= (self.viewport&.rect&.y || 0) + (self.viewport&.rect&.height || 0)
    mouse_x, mouse_y = mouse_pos
    return false if !mouse_x || !mouse_y
    return mouse_x >= 0 && mouse_x < total_width &&
           mouse_y >= 0 && mouse_y < total_height
  end

  #-----------------------------------------------------------------------------

  def busy?
    return !@captured.nil?
  end

  def changed?
    return !@changed_controls.nil?
  end

  def clear_changed
    @changed_controls = nil
  end

  def has_control?(id)
    return (@controls) ? !!@controls[id] : false
  end

  def get_control(id)
    return (@controls) ? @controls[id] : nil
  end

  #-----------------------------------------------------------------------------

  def draw_text(this_bitmap, text_x, text_y, this_text)
    this_bitmap.font.color = get_color_of(:text)
    text_size = this_bitmap.text_size(this_text.to_s)
    this_bitmap.draw_text(text_x, text_y, text_size.width, text_size.height, this_text.to_s, 0)
  end

  def repaint
    return if disposed?
    @controls.each_value { |c| c.repaint }
  end

  def refresh; end

  #-----------------------------------------------------------------------------

  def update
    return if disposed? || !@visible
    old_captured = @captured
    # Update captured control (if there is one)
    if @captured
      @captured.update
      @captured = nil if !@captured.busy?
    end
    # Update controls (except the captured control)
    if !@captured || !@captured.respond_to?("mouse_in_control?") ||
       !@captured.mouse_in_control?
      @controls.each_value do |c|
        next if old_captured && c == old_captured
        c.update
        @captured = c if c.busy?
      end
    end
    # Check for updated controls
    @controls.each_pair do |id, c|
      next if !c.changed?
      @changed_controls ||= {}
      @changed_controls[id] = c.value
      c.clear_changed
    end
    # Redraw controls if needed
    repaint
  end
end

#===============================================================================
# Controls are arranged in a list in self's bitmap. Each control is given an
# area of size "self's bitmap's width" x LINE_SPACING to draw itself in. A line
# can either contain just a control or a label with a control.
#===============================================================================
class UIControls::ListedContainer < UIControls::BaseContainer
  attr_accessor :label_offset_x, :label_offset_y
  attr_accessor :row_count, :pixel_offset

  LINE_SPACING         = 24
  HEADER_HEIGHT        = 32
  BUTTON_HEIGHT        = 20
  INLINE_BUTTON_WIDTH  = 50   # For small buttons next to text
  INLINE_BUTTON_HEIGHT = 20
  LIST_HEIGHT_PADDING  = 4   # For gap and border at top and bottom of list control
  OFFSET_FROM_LABEL_X  = 65
  OFFSET_FROM_LABEL_Y  = 0

  def initialize(x, y, width, height, viewport = nil)
    super
    @label_offset_x = OFFSET_FROM_LABEL_X
    @label_offset_y = OFFSET_FROM_LABEL_Y
    @row_count      = 0
    @pixel_offset   = 0
  end

  #-----------------------------------------------------------------------------

  def add_label(id, label, has_label = false)
    id = :"#{id}_label" if !has_label
    add_control(id, UIControls::Label.new(*control_size(has_label), @viewport, label), has_label)
  end

  def add_labelled_label(id, label, text)
    add_label(id, label)
    add_label(id, text, true)
  end

  def add_underlined_label(id, label)
    ctrl = UIControls::Label.new(*control_size, @viewport, label)
    ctrl.underlined = true
    add_control(id, ctrl)
  end

  def add_header_label(id, label)
    ctrl = UIControls::Label.new(*control_size, @viewport, label)
    ctrl.header = true
    add_control(id, ctrl)
  end

  def add_checkbox(id, value, has_label = false)
    add_control(id, UIControls::Checkbox.new(*control_size(has_label), @viewport, value), has_label)
  end

  def add_labelled_checkbox(id, label, value)
    add_label(id, label)
    add_checkbox(id, value, true)
  end

  def add_text_box(id, value, max_width = -1, has_label = false)
    size = control_size(has_label)
    size[0] = max_width if max_width > 0 && size[0] > max_width
    add_control(id, UIControls::TextBox.new(*size, @viewport, value), has_label)
  end

  def add_labelled_text_box(id, label, value, max_width = -1)
    add_label(id, label)
    add_text_box(id, value, max_width, true)
  end

  def add_number_slider(id, min_value, max_value, value, has_label = false)
    add_control(id, UIControls::NumberSlider.new(*control_size(has_label), @viewport, min_value, max_value, value), has_label)
  end

  def add_labelled_number_slider(id, label, min_value, max_value, value)
    add_label(id, label)
    add_number_slider(id, min_value, max_value, value, true)
  end

  def add_number_text_box(id, min_value, max_value, value, has_label = false)
    add_control(id, UIControls::NumberTextBox.new(*control_size(has_label), @viewport, min_value, max_value, value), has_label)
  end

  def add_labelled_number_text_box(id, label, min_value, max_value, value)
    add_label(id, label)
    add_number_text_box(id, min_value, max_value, value, true)
  end

  def add_fitted_number_text_box(id, min_value, max_value, value, has_label = false)
    add_control(id, UIControls::FittedNumberTextBox.new(*control_size(has_label), @viewport, min_value, max_value, value), has_label)
  end

  def add_labelled_fitted_number_text_box(id, label, min_value, max_value, value)
    add_label(id, label)
    add_number_text_box(id, min_value, max_value, value, true)
  end

  def add_button(id, button_text, button_width = -1, button_height = -1, has_label = false)
    size = control_size(has_label, true)
    size[0] = button_width if button_width > 0
    size[1] = button_height if button_height > 0
    add_control(id, UIControls::Button.new(*size, @viewport, button_text), has_label)
  end

  def add_labelled_button(id, label, button_text)
    add_label(id, label)
    add_button(id, button_text, true)
  end

  def add_labelled_inline_button(id, label, button_text)
    add_label(id, label)
    add_control(id, UIControls::Button.new(INLINE_BUTTON_WIDTH, INLINE_BUTTON_HEIGHT, @viewport, button_text), true)
  end

  def add_fitted_button(id, button_text, has_label = false)
    add_control(id, UIControls::FittedButton.new(*control_size(has_label, true), @viewport, button_text), has_label)
  end

  def add_labelled_fitted_button(id, label, button_text)
    add_label(id, label)
    add_fitted_button(id, button_text, true)
  end

  def add_list(id, rows, options, max_width = -1, has_label = false)
    size = control_size(has_label)
    size[0] = max_width if max_width > 0 && size[0] > max_width
    size[1] = (rows * UIControls::List::ROW_HEIGHT) + LIST_HEIGHT_PADDING
    add_control(id, UIControls::List.new(*size, @viewport, options), has_label, rows)
    # TODO: Find out where the -4 comes from.
    @controls[id].x -= 4
    increment_row_count(rows - 1) if has_label
    @pixel_offset += LIST_HEIGHT_PADDING + 2   # 2 is spacing between elements
  end

  def add_labelled_list(id, label, rows, options, max_width = -1)
    add_label(id, label)
    add_list(id, rows, options, max_width, true)
  end

  def add_dropdown_list(id, options, value, max_width = -1, has_label = false)
    size = control_size(has_label)
    size[0] = max_width if max_width > 0 && size[0] > max_width
    add_control(id, UIControls::DropdownList.new(*size, @viewport, options, value), has_label)
  end

  def add_labelled_dropdown_list(id, label, options, value, max_width = -1)
    add_label(id, label)
    add_dropdown_list(id, options, value, max_width, true)
  end

  def add_text_box_dropdown_list(id, options, value, max_width = -1, has_label = false)
    size = control_size(has_label)
    size[0] = max_width if max_width > 0 && size[0] > max_width
    add_control(id, UIControls::TextBoxDropdownList.new(*size, @viewport, options, value), has_label)
  end

  def add_labelled_text_box_dropdown_list(id, label, options, value, max_width = -1)
    add_label(id, label)
    add_text_box_dropdown_list(id, options, value, max_width, true)
  end

  def add_checkbox_list(id, rows, options, max_width, has_label = false)
    size = control_size(has_label)
    size[0] = max_width if max_width > 0 && size[0] > max_width
    size[1] = (rows * UIControls::List::ROW_HEIGHT) + LIST_HEIGHT_PADDING
    add_control(id, UIControls::CheckboxList.new(*size, @viewport, options), has_label, rows)
    # TODO: Find out where the -4 comes from.
    @controls[id].x -= 4
    increment_row_count(rows - 1) if has_label
    @pixel_offset += LIST_HEIGHT_PADDING + 2   # 2 is spacing between elements
  end

  def add_labelled_checkbox_list(id, label, rows, options, max_width = -1)
    @pixel_offset += 2
    add_label(id, label)
    add_checkbox_list(id, rows, options, max_width, true)
  end

  #-----------------------------------------------------------------------------

  def control_size(has_label = false, is_button = false)
    ctrl_height = (is_button) ? BUTTON_HEIGHT : LINE_SPACING
    if has_label
      return @width - @label_offset_x, ctrl_height - @label_offset_y
    end
    return @width, ctrl_height
  end

  def next_control_position(add_offset = false)
    row_x = self.x - @viewport.rect.x
    row_x += @label_offset_x if add_offset
    row_y = self.y - @viewport.rect.y + (@row_count * LINE_SPACING)
    row_y += @label_offset_y - LINE_SPACING if add_offset
    row_y += @pixel_offset
    return row_x, row_y
  end

  def add_control(id, control, add_offset = false, rows = 1)
    ctrl_x, ctrl_y = next_control_position(add_offset)
    case control
    when UIControls::List
      ctrl_x += 4
    when UIControls::Button, UIControls::FittedButton
      ctrl_x += 1
      ctrl_y += (LINE_SPACING - BUTTON_HEIGHT) / 2
    end
    add_control_at(id, ctrl_x, ctrl_y, control)
    increment_row_count(rows) if !add_offset
    @pixel_offset -= (LINE_SPACING - UIControls::List::ROW_HEIGHT) * (rows - 1) if control.is_a?(UIControls::List)
  end

  def increment_row_count(count = 1)
    @row_count += count
  end
end

#===============================================================================
#
#===============================================================================
class UIControls::ViewportedListedContainer < UIControls::ListedContainer
  def initialize(x, y, width, height, viewport = nil)
    if @screen_viewport
      super(x, y, width, height, viewport)
    else
      @screen_viewport = viewport
      new_viewport = Viewport.new(x, y, width, height)
      new_viewport.z = @screen_viewport.z + 1
      super(x, y, width, height, new_viewport)
    end
    @control_width_modifier = 0
  end

  #-----------------------------------------------------------------------------

  def mouse_pos
    mouse_coords = Mouse.getMousePos
    return nil, nil if !mouse_coords
    return nil, nil if mouse_coords[0] < (self.viewport&.rect&.x || 0)
    return nil, nil if mouse_coords[1] < (self.viewport&.rect&.y || 0)
    return nil, nil if mouse_coords[0] >= (self.viewport&.rect&.x || 0) + (self.viewport&.rect&.width || 0)
    return nil, nil if mouse_coords[1] >= (self.viewport&.rect&.y || 0) + (self.viewport&.rect&.height || 0)
    ret_x = mouse_coords[0] - (self.viewport&.rect.x || 0) + (self.viewport&.ox || 0)
    ret_y = mouse_coords[1] - (self.viewport&.rect.y || 0) + (self.viewport&.oy || 0)
    return ret_x, ret_y
  end

  def mouse_in_container?
    mouse_x, mouse_y = mouse_pos
    return false if !mouse_x || !mouse_y
    return mouse_x >= 0 && mouse_x < total_width &&
           mouse_y >= 0 && mouse_y < total_height
  end

  #-----------------------------------------------------------------------------

  def add_labelled_label_with_button(id, label, text, button_text, max_width = -1)
    add_label(id, label)
    text_area = control_size(true)
    text_area[0] = max_width if max_width > 0 && text_area[0] > max_width
    text_area[0] -= INLINE_BUTTON_WIDTH + 2   # Give space for button
    add_control(id, UIControls::Label.new(*text_area, @viewport, text), true)
    add_control(:"#{id}_button",
                UIControls::Button.new(INLINE_BUTTON_WIDTH, INLINE_BUTTON_HEIGHT, @viewport, button_text),
                true)
    @controls[:"#{id}_button"].x += text_area[0] + 1
  end

  def add_labelled_text_box_with_button(id, label, value, button_text, max_width = -1, max_text_box_width = -1, spacing = 4)
    add_label(id, label)
    text_area = control_size(true)
    text_area[0] = max_width if max_width > 0 && text_area[0] > max_width
    button_width = INLINE_BUTTON_WIDTH
    if max_text_box_width > 0 && text_area[0] - button_width - spacing > max_text_box_width
      button_width = text_area[0] - max_text_box_width - spacing
    end
    text_area[0] -= button_width + spacing   # Give space for button
    add_control(id, UIControls::TextBox.new(*text_area, @viewport, value), true)
    add_control(:"#{id}_button",
                UIControls::Button.new(button_width, INLINE_BUTTON_HEIGHT, @viewport, button_text),
                true)
    @controls[:"#{id}_button"].x += text_area[0] + spacing - 1
  end

  def add_labelled_2D_number_text_boxes(id1, id2, label, separator, units, min_value, max_value)
    add_label(:"#{id1}_label", label)
    # Create number text boxes
    number_control_width = 52
    spacing = 25
    text_spacing_after_box = 4
    2.times do |i|
      text_box = UIControls::FittedNumberTextBox.new(
        number_control_width, LINE_SPACING, @viewport, min_value, max_value, min_value
      )
      add_control([id1, id2][i], text_box, true)
      @controls[[id1, id2][i]].x += (number_control_width + spacing) * i
    end
    # Create labels
    if separator && separator != ""
      add_label(:"#{id1}_separator_label", separator, true)
      @controls[:"#{id1}_separator_label"].x += number_control_width + text_spacing_after_box
    end
    if units && units != ""
      add_label(:"#{id1}_units_label", units, true)
      @controls[:"#{id1}_units_label"].x += (number_control_width * 2) + spacing + text_spacing_after_box
    end
  end

  #-----------------------------------------------------------------------------

  def control_size(has_label = false, is_button = false)
    ctrl_height = (is_button) ? BUTTON_HEIGHT : LINE_SPACING
    if has_label
      return @width - @label_offset_x + @control_width_modifier, ctrl_height - @label_offset_y
    end
    return @width + @control_width_modifier, ctrl_height
  end

  def next_control_position(add_offset = false)
    row_x = 0
    row_x += @label_offset_x if add_offset
    row_y = @row_count * LINE_SPACING
    row_y += @label_offset_y - LINE_SPACING if add_offset
    row_y += @pixel_offset
    return row_x, row_y
  end
end

#===============================================================================
#
#===============================================================================
class UIControls::ScrollableListedContainer < UIControls::ViewportedListedContainer
  def initialize(x, y, width, height, viewport = nil)
    @screen_viewport = viewport
    view_width = width - UIControls::Scrollbar::SLIDER_WIDTH - Debug::EditorBase::ELEMENT_SPACING
    new_viewport = Viewport.new(x, y, view_width, height)
    new_viewport.z = @screen_viewport.z + 1
    super(x, y, view_width, height, new_viewport)
    initialize_vertical_scrollbar
    @control_width_modifier = -1   # Gives slightly more space for scrollbar
  end

  def initialize_vertical_scrollbar
    @scrollbar = UIControls::Scrollbar.new(@height, @screen_viewport, :vertical)
    @scrollbar.x = @viewport.rect.x + @viewport.rect.width + Debug::EditorBase::ELEMENT_SPACING
    @scrollbar.y = @viewport.rect.y
    @scrollbar.set_interactive_rects
  end

  def dispose
    super
    @scrollbar.dispose
  end

  #-----------------------------------------------------------------------------

  def total_height
    return @scrollbar.range
  end

  #-----------------------------------------------------------------------------

  def refresh_scrollbar_range
    max_y = 0
    @controls.each_value do |ctrl|
      extent = ctrl.y + ctrl.height
      max_y = extent if max_y < extent
    end
    @scrollbar.range = max_y
  end

  #-----------------------------------------------------------------------------

  def update_input_scroll_wheel
    return if !mouse_in_container?
    wheel_v = Input.scroll_v
    return if wheel_v == 0
    if wheel_v > 0   # Scroll up
      @scrollbar.slider_top -= UIControls::Scrollbar::SCROLL_DISTANCE
    elsif wheel_v < 0   # Scroll down
      @scrollbar.slider_top += UIControls::Scrollbar::SCROLL_DISTANCE
    end
  end

  def update
    super
    update_input_scroll_wheel
    @scrollbar.update
    @viewport.oy = @scrollbar.position
    @scrollbar.repaint
  end
end
