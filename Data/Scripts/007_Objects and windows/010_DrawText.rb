#===============================================================================
# Text colors.
#===============================================================================
# Unused
def ctag(color)
  return sprintf("<c=%s>", color.to_rgb32(true))
end

# Unused
def shadowctag(base, shadow)
  return sprintf("<c2=%s%s>", base.to_rgb15, shadow.to_rgb15)
end

# base and shadow are either instances of class Color, or are arrays containing
# 3 or 4 integers which are RGB(A) values.
def shadowc3tag(base, shadow)
  if base.is_a?(Color)
    base_text = base.to_rgb32
  else
    base_text = sprintf("%02X%02X%02X", base[0], base[1], base[2])
    base_text += sprintf("%02X", base[3]) if base[3]
  end
  if shadow.is_a?(Color)
    shadow_text = shadow.to_rgb32
  else
    shadow_text = sprintf("%02X%02X%02X", shadow[0], shadow[1], shadow[2])
    shadow_text += sprintf("%02X", shadow[3]) if shadow[3]
  end
  return sprintf("<c3=%s,%s>", base_text, shadow_text)
end

# Unused
def shadowctagFromColor(color)
  return shadowc3tag(color, color.get_contrast_color)
end

# Unused
def shadowctagFromRgb(param)
  return shadowctagFromColor(Color.new_from_rgb(param))
end

#===============================================================================
# CJK (Chinese, Japanese, Korean) Character Detection.
#===============================================================================
# Detects if a string (character or text) contains CJK characters
# Supports: Chinese (U+4E00-U+9FFF), Hiragana (U+3040-U+309F),
#           Katakana (U+30A0-U+30FF), Hangul (UAC00-UD7AF)
def is_CJK?(str)
  return false if !str || str.empty?
  return (str[/[\u4E00-\u9FFF\u3040-\u309F\u30A0-\u30FF\uAC00-\uD7AF]/]) ? true : false
end

#===============================================================================
# Format text.
#===============================================================================
# NOTE: All these appear as <XYZ> or <XYZ=ABC> or </XYZ>.
TEXT_FORMAT_CONTROLS = [
  "b", "i", "u", "s",   # Bold, italic, underline, strikethrough
  "outln", "outln2",    # Outline, thicker outline
  "fn", "fs", "o",      # Font name, font size, opacity
  "c", "c2", "c3",      # Colors
  "br",                 # Line break
  "r",                  # Right align until next line break
  "ac", "al", "ar",     # Center align, left align, right align
  "icon", "img"         # Icon, image segment
]

def text_format_regexp
  reg_string = "<" + "(\\/?)" + "(" + TEXT_FORMAT_CONTROLS.join("|") + ")" + "(\\s*\\=\\s*([^>]*))?" + ">"
  return Regexp.new(reg_string, Regexp::IGNORECASE)
end

def fmtEscape(text)
  if text[/[&<>]/]
    text2 = text.gsub(/&/, "&amp;")
    text2.gsub!(/</, "&lt;")
    text2.gsub!(/>/, "&gt;")
    return text2
  end
  return text
end

# Modifies text; does not return a modified copy of it.
def fmtReplaceEscapes(text)
  text.gsub!(/&lt;/, "<")
  text.gsub!(/&gt;/, ">")
  text.gsub!(/&apos;/, "'")
  text.gsub!(/&quot;/, "\"")
  text.gsub!(/&amp;/, "&")
  text.gsub!(/&m;/, "♂")
  text.gsub!(/&f;/, "♀")
  text.gsub!(/\005/, "\\")   # Escaped backslash, see def pbMessageDisplay_ReplaceMessageText
end

def toUnformattedText(text)
  text2 = text.dup   # A clone of frozen text would also be frozen
  pbMessageDisplay_ReplaceMessageText(nil, text2)
  text2 = text2.gsub(text_format_regexp, "")
  fmtReplaceEscapes(text2)
  return text2
end

def unformattedTextLength(text)
  return toUnformattedText(text).scan(/./m).length
end

def itemIconTag(item)
  return "" if !item
  if item.respond_to?("icon_name")
    return sprintf("<icon=%s>", item.icon_name)
  else
    ix = (item.icon_index % 16) * 24
    iy = (item.icon_index / 16) * 24
    return sprintf("<img=Graphics/System/Iconset|%d|%d|24|24>", ix, iy)
  end
end

def getFormattedTextForDims(bitmap, xDst, yDst, widthDst, heightDst, text, lineheight,
                            newlineBreaks = true, explicitBreaksOnly = false)
  # Ignore formatting controls that don't affect a character's size/shape/position
  text2 = text.gsub(/<(\/?)(c|c2|c3|o|u|s)(\s*\=\s*([^>]*))?>/i, "")
  # Turn <br> and </br> into line breaks
  text2.gsub!(/<(\/?)(br)(\s*\=\s*([^>]*))?>/i, "\n") if newlineBreaks
  return getFormattedText(bitmap, xDst, yDst, widthDst, heightDst,
                          text2, lineheight, newlineBreaks,
                          explicitBreaksOnly, true)
end

def getFormattedTextFast(bitmap, xDst, yDst, widthDst, heightDst, text, lineheight,
                         newlineBreaks = true, explicitBreaksOnly = false)
  x = y = 0
  characters = []
  textchunks = []
  textchunks.push(text)
  text = textchunks.join
  textchars = text.scan(/./m)
  lastword = [0, 0] # position of last word
  hadspace = false
  hadnonspace = false
  bold = bitmap.font.bold
  italic = bitmap.font.italic
  colorclone = bitmap.font.color
  defaultfontname = bitmap.font.name
  if defaultfontname.is_a?(Array)
    defaultfontname = defaultfontname.find { |i| Font.exist?(i) } || "Arial"
  elsif !Font.exist?(defaultfontname)
    defaultfontname = "Arial"
  end
  defaultfontname = defaultfontname.clone
  havenl = false
  position = 0
  while position < textchars.length
    yStart = 0
    xStart = 0
    width = (isWaitChar(textchars[position])) ? 0 : bitmap.text_size(textchars[position]).width
    if textchars[position] == "\n"
      if newlineBreaks   # treat newline as break
        havenl = true
        characters.push(["\n", x, (y * lineheight) + yDst, 0, lineheight, false, false,
                         false, colorclone, nil, false, false, "", 8, position, nil, 0])
        y += 1
        x = 0
        hadspace = true
        hadnonspace = false
        position += 1
        next
      else   # treat newline as space
        textchars[position] = " "
      end
    end
    isspace = (textchars[position][/\s/] || isWaitChar(textchars[position])) ? true : false
    isCJKChar = is_CJK?(textchars[position])
    if hadspace && (!isspace || textchars[position] == "\2") && !isCJKChar
      # set last word to here
      lastword[0] = characters.length
      lastword[1] = x
      hadspace = false
      hadnonspace = true
    elsif isspace && textchars[position] != "\2"   # Don't split words at an auto-resuming pause
      hadspace = true
    elsif isCJKChar || (lastword[1] == 0 && x + width + 2 > widthDst)
      # CJK characters can always break, treat each as a potential word boundary.
      # A word that is longer than a whole line can also break at any character.
      lastword[0] = characters.length
      lastword[1] = x
      hadspace = false
      hadnonspace = true
    end
    texty = (lineheight * y) + yDst + yStart - 2   # TEXT OFFSET
    # Push character
    if heightDst < 0 || yStart < yDst + heightDst
      havenl = true if isWaitChar(textchars[position])
      characters.push([textchars[position],
                       x + xStart, texty, width + 2, lineheight,
                       false, bold, italic, colorclone, nil, false, false,
                       defaultfontname, bitmap.font.size, position, nil, 0])
    end
    x += width
    if !explicitBreaksOnly && x + 2 > widthDst && lastword[1] != 0 &&
       (!hadnonspace || !hadspace) && textchars[position] != "\2"
      havenl = true
      characters.insert(lastword[0], ["\n", x, (y * lineheight) + yDst, 0, lineheight,
                                      false, false, false, colorclone, nil, false, false, "", 8, position])
      lastword[0] += 1
      y += 1
      x = 0
      (lastword[0]...characters.length).each do |i|
        characters[i][2] += lineheight
        charwidth = characters[i][3] - 2
        characters[i][1] = x
        x += charwidth
      end
      lastword[1] = 0
    end
    position += 1
  end
  # Eliminate spaces before newlines and pause character
  if havenl
    firstspace = -1
    characters.length.times do |i|
      if characters[i][5] != false   # If not a character
        firstspace = -1
      elsif (characters[i][0] == "\n" || isWaitChar(characters[i][0])) &&
            firstspace >= 0
        (firstspace...i).each { |j| characters[j] = nil }
        firstspace = -1
      elsif characters[i][0][/[ \r\t]/]
        firstspace = i if firstspace < 0
      else
        firstspace = -1
      end
    end
    if firstspace > 0
      (firstspace...characters.length).each { |j| characters[j] = nil }
    end
    characters.compact!
  end
  characters.each { |char| char[1] = xDst + char[1] }
  # Remove all characters with Y greater or equal to _yDst_+_heightDst_
  if heightDst >= 0
    characters.each_with_index do |char, i|
      characters[i] = nil if char[2] >= yDst + heightDst
    end
    characters.compact!
  end
  return characters
end

def isWaitChar(x)
  return ["\001", "\002"].include?(x)
end

def getLastParam(array, default)
  i = array.length - 1
  while i >= 0
    return array[i] if array[i]
    i -= 1
  end
  return default
end

def getLastColors(colorstack, opacitystack, defaultcolors)
  colors = getLastParam(colorstack, defaultcolors)
  opacity = getLastParam(opacitystack, 255)
  if opacity != 255
    colors = [
      Color.new(colors[0].red, colors[0].green, colors[0].blue, colors[0].alpha * opacity / 255),
      (colors[1]) ? Color.new(colors[1].red, colors[1].green, colors[1].blue, colors[1].alpha * opacity / 255) : nil
    ]
  end
  return colors
end

#===============================================================================
# Formats a string of text and returns an array containing a list of formatted
# characters.
#
# Parameters:
#   bitmap:         Source bitmap. Will be used to determine the default font of
#                   the text.
#   xDst:           X coordinate of the text's top left corner.
#   yDst:           Y coordinate of the text's top left corner.
#   widthDst:       Width of the text. Used to determine line breaks.
#   heightDst:      Height of the text. If -1, there is no height restriction.
#                   If 1 or greater, any characters exceeding the height are
#                   removed from the returned list.
#   newLineBreaks:  If true, newline characters will be treated as line breaks.
#                   The default is true.
#
# Return Values:
#   A list of formatted characters. Returns an empty array if _bitmap_ is nil
#   or disposed, or if _widthDst_ is 0 or less or _heightDst_ is 0.
#
# Formatting Specification:
# This function uses the following syntax when formatting the text.
#
#   <b> ... </b>       - Formats the text in bold.
#   <i> ... </i>       - Formats the text in italics.
#   <u> ... </u>       - Underlines the text.
#   <s> ... </s>       - Draws a strikeout line over the text.
#   <al> ... </al>     - Left-aligns the text. Causes line breaks before and
#                        after the text.
#   <r>                - Right-aligns the text until the next line break.
#   <ar> ... </ar>     - Right-aligns the text. Causes line breaks before and
#                        after the text.
#   <ac> ... </ac>     - Centers the text. Causes line breaks before and after
#                        the text.
#   <br>               - Causes a line break.
#   <c=X> ... </c>     - Color specification. A total of four formats are
#                        supported: RRGGBBAA, RRGGBB, 16-bit RGB, and
#                        Window_Base color numbers.
#   <c2=X> ... </c2>   - Color specification where the first half is the base
#                        color and the second half is the shadow color. 16-bit
#                        RGB is supported.
#
# Added 2009-10-20
#
#   <c3=B,S> ... </c3> - Color specification where B is the base color and S is
#                        the shadow color. B and/or S can be omitted. A total of
#                        four formats are supported: RRGGBBAA, RRGGBB, 16-bit
#                        RGB, and Window_Base color numbers.
#
# Added 2009-09-12
#
#   <o=X>              - Displays the text in the given opacity (0-255)
#
# Added 2009-10-19
#
#   <outln>            - Displays the text in outline format.
#
# Added 2010-05-12
#
#   <outln2>           - Displays the text in outline format (outlines more
#                        exaggerated).
#   <fn=X> ... </fn>   - Formats the text in the specified font, or Arial if the
#                        font doesn't exist.
#   <fs=X> ... </fs>   - Changes the font size to X.
#   <icon=X>           - Displays the icon X (in Graphics/Icons/).
#
# In addition, the syntax supports the following:
#   &apos; - Converted to "'".
#   &lt;   - Converted to "<".
#   &gt;   - Converted to ">".
#   &amp;  - Converted to "&".
#   &quot; - Converted to double quotation mark.
#
# To draw the characters, pass the returned array to the
# _drawFormattedChars_ function.
#===============================================================================
def getFormattedText(bitmap, xDst, yDst, widthDst, heightDst, text, lineheight = 32,
                     newlineBreaks = true, explicitBreaksOnly = false,
                     collapseAlignments = false, msg_window = nil)
  dummybitmap = nil
  if !bitmap || bitmap.disposed?   # allows function to be called with nil bitmap
    dummybitmap = Bitmap.new(1, 1)
    bitmap = dummybitmap
    return
  end
  if !bitmap || bitmap.disposed? || widthDst <= 0 || heightDst == 0 || text.length == 0
    return []
  end
  textchunks = []
  controls = []
#  oldtext = text
  pbMessageDisplay_ReplaceMessageText(msg_window, text)
  while text[text_format_regexp]
    textchunks.push($~.pre_match)
    if $~[3]
      controls.push([$~[2].downcase, $~[4], -1, $~[1] == "/"])
    else
      controls.push([$~[2].downcase, "", -1, $~[1] == "/"])
    end
    text = $~.post_match
  end
  if controls.length == 0
    text = text.dup
    fmtReplaceEscapes(text)
    ret = getFormattedTextFast(bitmap, xDst, yDst, widthDst, heightDst, text, lineheight,
                               newlineBreaks, explicitBreaksOnly)
    dummybitmap&.dispose
    return ret
  end
  x = y = 0
  characters = []
  charactersInternal = []
#  realtext = nil
#  realtextStart = ""
#  if !explicitBreaksOnly && textchunks.join.length == 0
#    # All commands occurred at the beginning of the text string
#    realtext = (newlineBreaks) ? text : text.gsub(/\n/, " ")
#    realtextStart = oldtext[0, oldtext.length - realtext.length]
#  end
  textchunks.push(text)
  textchunks.each { |chunk| fmtReplaceEscapes(chunk) }
  textlen = 0
  controls.each_with_index do |control, i|
    textlen += textchunks[i].scan(/./m).length
    control[2] = textlen
  end
  text = textchunks.join
  textchars = text.scan(/./m)
  colorstack = []
  boldcount = 0
  italiccount = 0
  outlinecount = 0
  underlinecount = 0
  strikecount = 0
  rightalign = 0
  outline2count = 0
  opacitystack = []
  oldfont = bitmap.font.clone
  defaultfontname = bitmap.font.name
  defaultfontsize = bitmap.font.size
  fontsize = defaultfontsize
  fontnamestack = []
  fontsizestack = []
  if msg_window
    defaultcolors = [msg_window.baseColor, msg_window.shadowColor]
  else
    defaultcolors = [oldfont.color.clone, nil]
  end
  if defaultfontname.is_a?(Array)
    defaultfontname = defaultfontname.find { |i| Font.exist?(i) } || "Arial"
  elsif !Font.exist?(defaultfontname)
    defaultfontname = "Arial"
  end
  defaultfontname = defaultfontname.clone
  fontname = defaultfontname
  alignstack = []
  lastword = [0, 0] # position of last word
  hadspace = false
  hadnonspace = false
  havenl = false
  position = 0
  while position <= textchars.length
    nextline = 0
    graphic = nil
    graphicX = 0
    graphicY = 0
    graphicWidth = nil
    graphicHeight = nil
    graphicRect = nil
    controls.length.times do |i|
      next if !controls[i] || controls[i][2] != position
      control = controls[i][0]
      param = controls[i][1]
      endtag = controls[i][3]
      case control
      when "c"
        if endtag
          colorstack.pop
        else
          color = Color.new_from_rgb(param)
          colorstack.push([color, nil])
        end
      when "c2"
        if endtag
          colorstack.pop
        else
          base = Color.new_from_rgb(param[0, 4])
          shadow = Color.new_from_rgb(param[4, 4])
          colorstack.push([base, shadow])
        end
      when "c3"
        if endtag
          colorstack.pop
        else
          param = param.split(",")
          # get pure colors unaffected by opacity
          oldColors = getLastParam(colorstack, defaultcolors)
          base = (param[0] && param[0] != "") ? Color.new_from_rgb(param[0]) : oldColors[0]
          shadow = (param[1] && param[1] != "") ? Color.new_from_rgb(param[1]) : oldColors[1]
          colorstack.push([base, shadow])
        end
      when "o"
        if endtag
          opacitystack.pop
        else
          opacitystack.push(param.sub(/\s+$/, "").to_i)
        end
      when "b"
        boldcount += ((endtag) ? -1 : 1)
      when "i"
        italiccount += ((endtag) ? -1 : 1)
      when "u"
        underlinecount += ((endtag) ? -1 : 1)
      when "s"
        strikecount += ((endtag) ? -1 : 1)
      when "outln"
        outlinecount += ((endtag) ? -1 : 1)
      when "outln2"
        outline2count += ((endtag) ? -1 : 1)
      when "fs"   # Font size
        if endtag
          fontsizestack.pop
        else
          fontsizestack.push(param.sub(/\s+$/, "").to_i)
        end
        fontsize = getLastParam(fontsizestack, defaultfontsize)
        bitmap.font.size = fontsize
      when "fn"   # Font name
        if endtag
          fontnamestack.pop
        else
          fontname = param.sub(/\s+$/, "")
          fontnamestack.push((Font.exist?(fontname)) ? fontname : "Arial")
        end
        fontname = getLastParam(fontnamestack, defaultfontname)
        bitmap.font.name = fontname
      when "ar"   # Right align
        if endtag
          alignstack.pop
        else
          alignstack.push(1)
        end
        nextline = 1 if x > 0 && nextline == 0
      when "al"   # Left align
        if endtag
          alignstack.pop
        else
          alignstack.push(0)
        end
        nextline = 1 if x > 0 && nextline == 0
      when "ac"   # Center align
        if endtag
          alignstack.pop
        else
          alignstack.push(2)
        end
        nextline = 1 if x > 0 && nextline == 0
      when "icon"   # Icon
        if !endtag
          param = param.sub(/\s+$/, "")
          graphic = "Graphics/Icons/#{param}"
          controls[i] = nil   # Set to nil and break because icon counts as a character
          break
        end
      when "img"   # Icon
        if !endtag
          param = param.sub(/\s+$/, "")
          param = param.split("|")
          graphic = param[0]
          if param.length > 1
            graphicX = param[1].to_i
            graphicY = param[2].to_i
            graphicWidth = param[3].to_i
            graphicHeight = param[4].to_i
          end
          controls[i] = nil   # Set to nil and break because img counts as a character
          break
        end
      when "br"   # Line break
        nextline += 1 if !endtag
      when "r"   # Right align this line
        if !endtag
          x = 0
          rightalign = 1
          lastword = [characters.length, x]
        end
      end
      controls[i] = nil
    end
    break if position == textchars.length && !graphic
    # Don't start a new line if there is no more text or graphic to put on it
    if nextline > 0 && !graphic && textchars[position..-1].all? { |ch| isWaitChar(ch) } &&
       controls.none? { |ctrl| ctrl && ["icon", "img"].include?(ctrl[0]) }
      nextline = 0
    end
    bitmap.font.bold = (boldcount > 0)
    bitmap.font.italic = (italiccount > 0)
    if graphic
      whole_graphic = !graphicWidth
      if !graphicWidth
        tempgraphic = Bitmap.new(graphic)
        graphicWidth = tempgraphic.width
        graphicHeight = tempgraphic.height
        tempgraphic.dispose
      end
      width = graphicWidth   # +8  # No padding
      xStart = 0   # 4
      yStart = [(lineheight / 2) - (graphicHeight / 2), 0].max
      yStart += 4 if !whole_graphic || graphicHeight > lineheight   # TEXT OFFSET
      graphicRect = Rect.new(graphicX, graphicY, graphicWidth, graphicHeight)
    else
      xStart = 0
      yStart = 0
      width = 0
      if textchars[position]
        width = (isWaitChar(textchars[position])) ? 0 : bitmap.text_size(textchars[position]).width
      end
      width += 2 if width > 0 && outline2count > 0
    end
    if rightalign == 1 && nextline == 0
      alignment = 1
    else
      alignment = getLastParam(alignstack, 0)
    end
    nextline.times do
      havenl = true
      characters.push(["\n", x, (y * lineheight) + yDst, 0, lineheight, false, false, false,
                       defaultcolors[0], defaultcolors[1], false, false, "", 8, position - 1, nil, 0])
      charactersInternal.push([alignment, y, 0])
      y += 1
      x = 0
      rightalign = 0
      lastword = [characters.length, x]
      hadspace = false
      hadnonspace = false
    end
    if !graphic && textchars[position] == "\n"
      if newlineBreaks
        if nextline == 0
          havenl = true
          characters.push(["\n", x, (y * lineheight) + yDst, 0, lineheight, false, false, false,
                           defaultcolors[0], defaultcolors[1], false, false, "", 8, position, nil, 0])
          charactersInternal.push([alignment, y, 0])
          y += 1
          x = 0
        end
        rightalign = 0
        hadspace = true
        hadnonspace = false
        position += 1
        next
      else
        textchars[position] = " "
        width = bitmap.text_size(textchars[position]).width
        width += 2 if width > 0 && outline2count > 0
      end
    end
    isspace = false
    isCJKChar = false
    if !graphic && textchars[position]
      isspace = (textchars[position][/\s/] || isWaitChar(textchars[position])) ? true : false
      isCJKChar = is_CJK?(textchars[position])
    end
    if hadspace && (!isspace || textchars[position] == "\2") && !isCJKChar
      # set last word to here
      lastword[0] = characters.length
      lastword[1] = x
      hadspace = false
      hadnonspace = true
    elsif isspace && textchars[position] != "\2"   # Don't split words at an auto-resuming pause
      hadspace = true
    elsif isCJKChar || (graphic && characters.last && characters.last[5]) ||
          (lastword[1] == 0 && x + width + 2 > widthDst)
      # CJK characters and graphics next to each other can always break, treat each
      # as a potential word boundary. A word that is longer than a whole line can
      # also break at any character.
      lastword[0] = characters.length
      lastword[1] = x
      hadspace = false
      hadnonspace = true
    end
    texty = (lineheight * y) + yDst + yStart - 2   # TEXT OFFSET
    colors = getLastColors(colorstack, opacitystack, defaultcolors)
    # Push character
    if heightDst < 0 || texty < yDst + heightDst
      havenl = true if !graphic && isWaitChar(textchars[position])
      extraspace = (!graphic && italiccount > 0) ? 2 + (width / 2) : 2
      if graphic || textchars[position]
        characters.push([graphic || textchars[position],
                         x + xStart, texty, width + extraspace, lineheight,
                         (graphic) ? true : false,
                         (boldcount > 0), (italiccount > 0), colors[0], colors[1],
                         (underlinecount > 0), (strikecount > 0), fontname, fontsize,
                         position, graphicRect,
                         ((outlinecount > 0) ? 1 : 0) + ((outline2count > 0) ? 2 : 0)])
      end
      charactersInternal.push([alignment, y, xStart, textchars[position], extraspace])
    end
    x += width
    if !explicitBreaksOnly && x + 2 > widthDst && lastword[1] != 0 &&
       (!hadnonspace || !hadspace) && (graphic || textchars[position] != "\2")
      havenl = true
      last_position = (lastword[0] > 0) ? characters[lastword[0] - 1][14] : position
      characters.insert(lastword[0], ["\n", x, (y * lineheight) + yDst, 0, lineheight,
                                      false, false, false,
                                      defaultcolors[0], defaultcolors[1],
                                      false, false, "", 8, last_position, nil])
      charactersInternal.insert(lastword[0], [alignment, y, 0])
      lastword[0] += 1
      y += 1
      x = 0
      (lastword[0]...characters.length).each do |i|
        characters[i][2] += lineheight
        charactersInternal[i][1] += 1
        extraspace = (charactersInternal[i][4]) ? charactersInternal[i][4] : 0
        charwidth = characters[i][3] - extraspace
        characters[i][1] = x + charactersInternal[i][2]
        x += charwidth
      end
      lastword[1] = 0
    end
    position += 1 if !graphic
  end
  # This code looks at whether the text occupies exactly two lines when
  # displayed. If it does, it balances the length of each line.
#  # Count total number of lines
#  numlines = (x==0 && y>0) ? y : y+1
#  if numlines==2 && realtext && !realtext[/\n/] && realtext.length>=50
#    # Set half to middle of text (known to contain no formatting)
#    half = realtext.length/2
#    leftSearch  = 0
#    rightSearch = 0
#    # Search left for a space
#    i = half
#    while i>=0
#      break if realtext[i,1][/\s/]||isWaitChar(realtext[i,1])   # found a space
#      leftSearch += 1
#      i -= 1
#    end
#    # Search right for a space
#    i = half
#    while i<realtext.length
#      break if realtext[i,1][/\s/]||isWaitChar(realtext[i,1])   # found a space
#      rightSearch += 1
#      i += 1
#    end
#    # Move half left or right whichever is closer
#    trialHalf = half+((rightSearch<leftSearch) ? rightSearch : -leftSearch)
#    if trialHalf!=0 && trialHalf!=realtext.length
#      # Insert newline and re-call this function (force newlineBreaksOnly)
#      newText = realtext.clone
#      if isWaitChar(newText[trialHalf,1])
#        # insert after wait character
#        newText.insert(trialHalf+1,"\n")
#      else
#        # remove spaces after newline
#        newText.insert(trialHalf,"\n")
#        newText.gsub!(/\n\s+/,"\n")
#      end
#      bitmap.font = oldfont
#      dummybitmap.dispose if dummybitmap
#      return getFormattedText(dummybitmap ? nil : bitmap,xDst,yDst,
#         widthDst,heightDst,realtextStart+newText,
#         lineheight,true,explicitBreaksOnly)
#    end
#  end
  if havenl
    # Eliminate spaces before newlines and pause character
    firstspace = -1
    characters.length.times do |i|
      if characters[i][5] != false # If not a character
        firstspace = -1
      elsif (characters[i][0] == "\n" || isWaitChar(characters[i][0])) &&
            firstspace >= 0
        (firstspace...i).each do |j|
          characters[j] = nil
          charactersInternal[j] = nil
        end
        firstspace = -1
      elsif characters[i][0][/[ \r\t]/]
        firstspace = i if firstspace < 0
      else
        firstspace = -1
      end
    end
    if firstspace > 0
      (firstspace...characters.length).each do |j|
        characters[j] = nil
        charactersInternal[j] = nil
      end
    end
    characters.compact!
    charactersInternal.compact!
  end
  # Calculate Xs based on alignment
  # First, find all text runs with the same alignment on the same line
  totalwidth = 0
  widthblocks = []
  lastalign = 0
  lasty = 0
  runstart = 0
  characters.length.times do |i|
    c = characters[i]
    if i > 0 && (charactersInternal[i][0] != lastalign ||
       charactersInternal[i][1] != lasty)
      # Found end of run
      widthblocks.push([runstart, i, lastalign, totalwidth, lasty])
      runstart = i
      totalwidth = 0
    end
    lastalign = charactersInternal[i][0]
    lasty = charactersInternal[i][1]
    extraspace = (charactersInternal[i][4]) ? charactersInternal[i][4] : 0
    totalwidth = c[1] + c[3] - extraspace if c[5] || !c[0][/[\s\1\2]/]
  end
  widthblocks.push([runstart, characters.length, lastalign, totalwidth, lasty])
  if collapseAlignments
    # Calculate the total width of each line
    totalLineWidths = []
    widthblocks.each do |block|
      y = block[4]
      totalLineWidths[y] = 0 if !totalLineWidths[y]
      if totalLineWidths[y] != 0
        # padding in case more than one line has different alignments
        totalLineWidths[y] += 16
      elsif block[2] == 1
        totalLineWidths[y] += 6   # Right-aligned text has a gap after it
      end
      totalLineWidths[y] += block[3]
    end
    # Calculate a new width for the next step
    widthDst = [widthDst, totalLineWidths.compact.max || 0].min
  end
  # Now, based on the text runs found, recalculate Xs
  widthblocks.each do |block|
    next if block[0] >= block[1]
    (block[0]...block[1]).each do |i|
      case block[2]
      when 1 then characters[i][1] = xDst + [widthDst - block[3] - 4, 0].max + characters[i][1]
      when 2 then characters[i][1] = xDst + ((widthDst / 2) - (block[3] / 2)) + characters[i][1]
      else        characters[i][1] = xDst + characters[i][1]
      end
    end
  end
  # Remove all characters with Y greater or equal to _yDst_+_heightDst_
  characters.delete_if { |ch| ch[2] >= yDst + heightDst } if heightDst >= 0
  # Line up the bottom of smaller text with other text on the same line
  line_font_sizes = {}   # Largest font size at each Y
  characters.each do |ch|
    next if ch[5] || ch[0][/\s/] || isWaitChar(ch[0])   # Is a graphic or can't be seen
    line_font_sizes[ch[2]] = [line_font_sizes[ch[2]] || 0, ch[13]].max
  end
  characters.each do |ch|
    next if ch[5] || ch[0] == "\n"
    font_size = [line_font_sizes[ch[2]] || 0, defaultfontsize].min
    next if ch[13] >= font_size
    # The bottom of a letter is about 80% of the font size from its top
    offset = [((font_size - ch[13]) * 0.8).round, ch[4] - 1].min
    ch[2] += offset
    ch[4] -= offset
  end
  bitmap.font = oldfont
  dummybitmap&.dispose
  return characters
end

#===============================================================================
# Draw text and images on a bitmap.
#===============================================================================
def getLineBrokenText(bitmap, value, width, dims)
  x = 0
  y = 0
  textheight = 0
  ret = []
  if dims
    dims[0] = 0
    dims[1] = 0
  end
  line = 0
  position = 0
  column = 0
  return ret if !bitmap || bitmap.disposed? || width <= 0
  textmsg = value.dup   # A clone of a frozen value would also be frozen
  ret.push(["", 0, 0, 0, bitmap.text_size("X").height, 0, 0, 0, 0])
  while (c = textmsg.slice!(/\n|[\u4E00-\u9FFF\u3040-\u309F\u30A0-\u30FF\uAC00-\uD7AF]|(\S*([ \r\t\f]?))/)) != nil
    break if c == ""
    length = c.scan(/./m).length
    ccheck = c
    if ccheck == "\n"
      ret.push(["\n", x, y, 0, textheight, line, position, column, 0])
      x = 0
      y += (textheight == 0) ? bitmap.text_size("X").height : textheight
      line += 1
      textheight = 0
      column = 0
      position += length
      ret.push(["", x, y, 0, textheight, line, position, column, 0])
      next
    end
    words = [ccheck]
    words.length.times do |i|
      word = words[i]
      next if nil_or_empty?(word)
      textSize = bitmap.text_size(word)
      textwidth = textSize.width
      if x > 0 && x + textwidth >= width - 2
        # Zero-length word break
        ret.push(["", x, y, 0, textheight, line, position, column, 0])
        x = 0
        column = 0
        y += (textheight == 0) ? bitmap.text_size("X").height : textheight
        line += 1
        textheight = 0
      end
      textheight = [textheight, textSize.height].max
      ret.push([word, x, y, textwidth, textheight, line, position, column, length])
      x += textwidth
      dims[0] = x if dims && dims[0] < x
    end
    position += length
    column += length
  end
  dims[1] = y + textheight if dims
  return ret
end

def getLineBrokenChunks(bitmap, value, width, dims, plain = false)
  x = 0
  y = 0
  ret = []
  if dims
    dims[0] = 0
    dims[1] = 0
  end
  re = /<c=([^>]+)>/
  reNoMatch = /<c=[^>]+>/
  return ret if !bitmap || bitmap.disposed? || width <= 0
  textmsg = value.dup   # A clone of a frozen value would also be frozen
  color = Font.default_color
  while (c = textmsg.slice!(/\n|(([^\s\-\u4E00-\u9FFF\u3040-\u309F\u30A0-\u30FF\uAC00-\uD7AF]*[\u4E00-\u9FFF\u3040-\u309F\u30A0-\u30FF\uAC00-\uD7AF]))|[^ \r\t\f\n\-]*\-+|(\S*([ \r\t\f]?))/)) != nil
    break if c == ""
    ccheck = c
    if ccheck == "\n"
      x = 0
      y += 32
      next
    end
    textcols = []
    if ccheck[/</] && !plain
      ccheck.scan(re) { textcols.push(Color.new_from_rgb($1)) }
      words = ccheck.split(reNoMatch)   # must have no matches because split can include match
    else
      words = [ccheck]
    end
    words.length.times do |i|
      word = words[i]
      if word && word != ""
        textSize = bitmap.text_size(word)
        textwidth = textSize.width
        if x > 0 && x + textwidth > width
          minTextSize = bitmap.text_size(word.gsub(/\s*/, ""))
          if x > 0 && x + minTextSize.width > width
            x = 0
            y += 32
          end
        end
        ret.push([word, x, y, textwidth, 32, color])
        x += textwidth
        dims[0] = x if dims && dims[0] < x
      end
      color = textcols[i] if textcols[i]
    end
  end
  dims[1] = y + 32 if dims
  return ret
end

def renderLineBrokenChunks(bitmap, xDst, yDst, normtext, maxheight = 0)
  normtext.each do |text|
    width = text[3]
    textx = text[1] + xDst
    texty = text[2] + yDst
    if maxheight == 0 || text[2] < maxheight
      bitmap.font.color = text[5]
      bitmap.draw_text(textx, texty, width + 2, text[4], text[0])
    end
  end
end

def renderLineBrokenChunksWithShadow(bitmap, xDst, yDst, normtext, maxheight, baseColor, shadowColor)
  normtext.each do |text|
    next if maxheight != 0 && text[2] >= maxheight
    textx = text[1] + xDst
    texty = text[2] + yDst
    width = text[3]
    height = text[4]
    text = text[0]
    bitmap.font.color = shadowColor
    bitmap.draw_text(textx + 2, texty, width + 2, height, text)
    bitmap.draw_text(textx, texty + 2, width + 2, height, text)
    bitmap.draw_text(textx + 2, texty + 2, width + 2, height, text)
    bitmap.font.color = baseColor
    bitmap.draw_text(textx, texty, width + 2, height, text)
  end
end

def drawBitmapBuffer(chars)
  width = 1
  height = 1
  chars.each do |ch|
    chx = ch[1] + ch[3]
    chy = ch[2] + ch[4]
    width = chx if width < chx
    height = chy if height < chy
  end
  buffer = Bitmap.new(width, height)
  drawFormattedChars(buffer, chars)
  return buffer
end

def drawSingleFormattedChar(bitmap, ch)
  if ch[5]   # If a graphic
    graphic = Bitmap.new(ch[0])
    graphicRect = ch[15]
    bitmap.blt(ch[1], ch[2] - (bitmap.text_offset_y || 0), graphic, graphicRect, ch[8].alpha)
    graphic.dispose
    return
  end
  bitmap.font.size = ch[13] if bitmap.font.size != ch[13]
  if ch[9]   # shadow
    if ch[10]   # underline
      bitmap.fill_rect(ch[1], ch[2] + ch[4] - [(ch[4] - bitmap.font.size) / 2, 0].max - 2 - (bitmap.text_offset_y || 0),
                       ch[3], 4, ch[9])
    end
    if ch[11]   # strikeout
      bitmap.fill_rect(ch[1], ch[2] + 2 + (ch[4] / 2) - (bitmap.text_offset_y || 0), ch[3], 4, ch[9])
    end
  end
  if ch[0] == "\n" || ch[0] == "\r" || ch[0] == " " || isWaitChar(ch[0])
    bitmap.font.color = ch[8] if bitmap.font.color != ch[8]
  else
    bitmap.font.bold = ch[6] if bitmap.font.bold != ch[6]
    bitmap.font.italic = ch[7] if bitmap.font.italic != ch[7]
    bitmap.font.name = ch[12] if bitmap.font.name != ch[12]
    offset = 0
    if ch[9]   # shadow
      bitmap.font.color = ch[9]
      if (ch[16] & 1) != 0   # outline
        offset = 1
        bitmap.draw_text(ch[1], ch[2], ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1], ch[2] + 1, ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1], ch[2] + 2, ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 1, ch[2], ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 1, ch[2] + 2, ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2], ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2] + 1, ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2] + 2, ch[3] + 2, ch[4], ch[0])
      elsif (ch[16] & 2) != 0   # outline 2
        offset = 2
        bitmap.draw_text(ch[1], ch[2], ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1], ch[2] + 2, ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1], ch[2] + 4, ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2], ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2] + 4, ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 4, ch[2], ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 4, ch[2] + 2, ch[3] + 4, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 4, ch[2] + 4, ch[3] + 4, ch[4], ch[0])
      else
        bitmap.draw_text(ch[1] + 2, ch[2], ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1], ch[2] + 2, ch[3] + 2, ch[4], ch[0])
        bitmap.draw_text(ch[1] + 2, ch[2] + 2, ch[3] + 2, ch[4], ch[0])
      end
    end
    bitmap.font.color = ch[8] if bitmap.font.color != ch[8]
    bitmap.draw_text(ch[1] + offset, ch[2] + offset, ch[3], ch[4], ch[0])
  end
  if ch[10]   # underline
    bitmap.fill_rect(ch[1], ch[2] + ch[4] - [(ch[4] - bitmap.font.size) / 2, 0].max - 2 - (bitmap.text_offset_y || 0),
                     ch[3] - 2, 2, ch[8])
  end
  if ch[11]   # strikeout
    bitmap.fill_rect(ch[1], ch[2] + 2 + (ch[4] / 2) - (bitmap.text_offset_y || 0), ch[3] - 2, 2, ch[8])
  end
end

def drawFormattedChars(bitmap, chars)
  return if chars.length == 0 || !bitmap || bitmap.disposed?
  oldfont = bitmap.font.clone
  chars.each do |ch|
    drawSingleFormattedChar(bitmap, ch)
  end
  bitmap.font = oldfont
end

# Unused
def drawTextTable(bitmap, x, y, totalWidth, rowHeight, columnWidthPercents, table)
  yPos = y
  table.length.times do |i|
    row = table[i]
    xPos = x
    row.length.times do |j|
      cell = row[j]
      cellwidth = columnWidthPercents[j] * totalWidth / 100
      chars = getFormattedText(bitmap, xPos, yPos, cellwidth, -1, cell, rowHeight)
      drawFormattedChars(bitmap, chars)
      xPos += cellwidth
    end
    yPos += rowHeight
  end
end

def drawTextEx(bitmap, x, y, width, numlines, text, baseColor, shadowColor)
  normtext = getLineBrokenChunks(bitmap, text, width, nil, true)
  renderLineBrokenChunksWithShadow(bitmap, x, y, normtext, numlines * 32,
                                   baseColor, shadowColor)
end

def drawFormattedTextEx(bitmap, x, y, width, text, baseColor = nil, shadowColor = nil, lineheight = 32)
  base = (baseColor) ? baseColor.clone : Color.new(96, 96, 96)
  shadow = (shadowColor) ? shadowColor.clone : Color.new(208, 208, 200)
  text = shadowc3tag(base, shadow) + text
  chars = getFormattedText(bitmap, x, y, width, -1, text, lineheight)
  drawFormattedChars(bitmap, chars)
end

# Unused
def pbDrawShadow(bitmap, x, y, width, height, string)
  return if !bitmap || !string
  pbDrawShadowText(bitmap, x, y, width, height, string, nil, bitmap.font.color)
end

def pbDrawPlainText(bitmap, x, y, width, height, string, baseColor, align = 0)
  return if !bitmap || !string
  width = bitmap.text_size(string).width + 1 if width < 0
  height = bitmap.text_size(string).height + 1 if height < 0
  if baseColor && baseColor.alpha > 0
    bitmap.font.color = baseColor
    bitmap.draw_text(x, y, width, height, string, align)
  end
end

def pbDrawShadowText(bitmap, x, y, width, height, string, baseColor, shadowColor = nil, align = 0)
  return if !bitmap || !string
  width = bitmap.text_size(string).width + 1 if width < 0
  height = bitmap.text_size(string).height + 1 if height < 0
  if shadowColor && shadowColor.alpha > 0
    bitmap.font.color = shadowColor
    bitmap.draw_text(x + 2, y, width, height, string, align)
    bitmap.draw_text(x, y + 2, width, height, string, align)
    bitmap.draw_text(x + 2, y + 2, width, height, string, align)
  end
  if baseColor && baseColor.alpha > 0
    bitmap.font.color = baseColor
    bitmap.draw_text(x, y, width, height, string, align)
  end
end

def pbDrawOutlineText(bitmap, x, y, width, height, string, baseColor, shadowColor = nil, align = 0)
  return if !bitmap || !string
  width = bitmap.text_size(string).width + 4 if width < 0
  height = bitmap.text_size(string).height + 4 if height < 0
  if shadowColor && shadowColor.alpha > 0
    bitmap.font.color = shadowColor
    bitmap.draw_text(x - 2, y - 2, width, height, string, align)
    bitmap.draw_text(x, y - 2, width, height, string, align)
    bitmap.draw_text(x + 2, y - 2, width, height, string, align)
    bitmap.draw_text(x - 2, y, width, height, string, align)
    bitmap.draw_text(x + 2, y, width, height, string, align)
    bitmap.draw_text(x - 2, y + 2, width, height, string, align)
    bitmap.draw_text(x, y + 2, width, height, string, align)
    bitmap.draw_text(x + 2, y + 2, width, height, string, align)
  end
  if baseColor && baseColor.alpha > 0
    bitmap.font.color = baseColor
    bitmap.draw_text(x, y, width, height, string, align)
  end
end

# Draws text on a bitmap. _textpos_ is an array of text commands. Each text
# command is an array that contains the following:
#  0 - Text to draw
#  1 - X coordinate
#  2 - Y coordinate
#  3 - Text alignment. Is one of :left (or false or 0), :right (or true or 1) or
#      :center (or 2). If anything else, the text is left aligned.
#  4 - Base color
#  5 - Shadow color. If nil, there is no shadow.
#  6 - If :outline (or true or 1), the text has a full outline. If :none (or the
#      shadow color is nil), there is no shadow. Otherwise, the text has a shadow.
def pbDrawTextPositions(bitmap, textpos)
  textpos.each do |i|
    textsize = bitmap.text_size(i[0])
    x = i[1]
    y = i[2]
    case i[3]
    when :right, true, 1   # right align
      x -= textsize.width
    when :center, 2   # centered
      x -= (textsize.width / 2)
    end
    i[6] = :none if !i[5]   # No shadow color given, draw plain text
    case i[6]
    when :outline, true, 1   # outline text
      pbDrawOutlineText(bitmap, x, y, textsize.width, textsize.height, i[0], i[4], i[5])
    when :none
      pbDrawPlainText(bitmap, x, y, textsize.width, textsize.height, i[0], i[4])
    else
      pbDrawShadowText(bitmap, x, y, textsize.width, textsize.height, i[0], i[4], i[5])
    end
  end
end

#===============================================================================
# Draw images on a bitmap.
#===============================================================================
def pbCopyBitmap(dstbm, srcbm, x, y, opacity = 255)
  rc = Rect.new(0, 0, srcbm.width, srcbm.height)
  dstbm.blt(x, y, srcbm, rc, opacity)
end

def pbDrawImagePositions(bitmap, textpos)
  textpos.each do |i|
    srcbitmap = AnimatedBitmap.new(pbBitmapName(i[0]))
    x = i[1]
    y = i[2]
    srcx = i[3] || 0
    srcy = i[4] || 0
    width = (i[5] && i[5] >= 0) ? i[5] : srcbitmap.width
    height = (i[6] && i[6] >= 0) ? i[6] : srcbitmap.height
    srcrect = Rect.new(srcx, srcy, width, height)
    bitmap.blt(x, y, srcbitmap.bitmap, srcrect)
    srcbitmap.dispose
  end
end
