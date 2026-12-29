IGNORE = %w(the of a and to for as by in with px iOS iPhone iPad SketchContentSync LayerRenamer SketchRunner Gridy Looper SizeArtboard Shapr nSlicer Click-Thru ColorSpark ImageOptim LaTeX PaintCode RealtimeBoard DevTools TinyFaces NoPrint CloudApp ViewController SelectPlus)
UPCASE = %w(ae ps html ui sf css rtl json jsx scss rgb hsl hex vr svg svgo pdf png sd ds afux qr wcag vk)

def titlefy string
  return string if IGNORE.include? string

  words = string.gsub('.sketchplugin','').gsub('-',' ').split(' ')
  return string if words.count == 1

  words.map do |word|
    if IGNORE.include? word
      word
    elsif UPCASE.include? word.downcase
      word.upcase
    else
      word.capitalize
    end
  end.join(' ')
end
