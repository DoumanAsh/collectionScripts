" Sloppy Twine syntax (primary target is twee 3)

if exists('b:current_syntax')
  finish
endif

" HTML (for normal passage content)
syntax include @tweeHTML syntax/html.vim
unlet! b:current_syntax

" JavaScript (for [script] passages)
syntax include @tweeJavaScript syntax/javascript.vim
unlet! b:current_syntax

" CSS (for [stylesheet] passages)
syntax include @tweeCSS syntax/css.vim
unlet! b:current_syntax

" JSON (for StoryData)
syntax include @tweeJSON syntax/json.vim
unlet! b:current_syntax

" ---------------------------------------------------------------------------
" Passage header: :: Name [tags] {"metadata":...}
" ---------------------------------------------------------------------------
" Header line starts with ::
syntax match tweeHeaderStart /^::/ nextgroup=tweePassageName skipwhite

" Passage name: everything until [ or { or end of line
" (escaped \[ \{ \] \} are allowed in names)
syntax match tweePassageName
      \ /\%(\\\@<!\\.\|[^{[\n]\)\+/
      \ contained
      \ nextgroup=tweeTagBlock,tweeMetadata
      \ skipwhite

" Tag block: [tag1 tag2]
syntax region tweeTagBlock
      \ matchgroup=tweeTagDelim
      \ start=/\[/
      \ end=/]/
      \ contained
      \ contains=tweeTag,tweeSpecialTag
      \ nextgroup=tweeMetadata
      \ skipwhite
      \ oneline

syntax match tweeTag /[^\]\s]\+/ contained
syntax keyword tweeSpecialTag contained script stylesheet

" Metadata: inline JSON object on the header line
syntax region tweeMetadata
      \ matchgroup=tweeMetaDelim
      \ start=/{/
      \ end=/}/
      \ contained
      \ contains=@tweeJSON
      \ oneline
      \ keepend

" ---------------------------------------------------------------------------
" Special passages by name (StoryData → JSON body)
" ---------------------------------------------------------------------------
" Match a StoryData header, then treat following lines as JSON until next ::
syntax region tweeStoryData
      \ start=/^::\s*StoryData\>/
      \ end=/^::/me=s-1
      \ contains=tweeHeaderStart,tweePassageName,tweeTagBlock,tweeMetadata,@tweeJSON
      \ keepend

" ---------------------------------------------------------------------------
" Script / stylesheet tagged passages
" ---------------------------------------------------------------------------
" [script] → JavaScript until next passage header
syntax region tweeScriptPassage
      \ start=/^::.\{-}\[\%([^\]]*\)\s*script\s*\%([^\]]*\)\]/
      \ end=/^::/me=s-1
      \ contains=tweeHeaderStart,tweePassageName,tweeTagBlock,tweeMetadata,@tweeJavaScript
      \ keepend

" [stylesheet] → CSS until next passage header
syntax region tweeStylePassage
      \ start=/^::.\{-}\[\%([^\]]*\)\s*stylesheet\s*\%([^\]]*\)\]/
      \ end=/^::/me=s-1
      \ contains=tweeHeaderStart,tweePassageName,tweeTagBlock,tweeMetadata,@tweeCSS
      \ keepend

" ---------------------------------------------------------------------------
" Normal passage content (HTML + Twine markup)
" ---------------------------------------------------------------------------
" Default body: from after a header until next header
" We highlight Twine-specific markup on top of HTML.

" Links: [[text]], [[text|Passage]], [[text->Passage]], [[Passage<-text]]
syntax region tweeLink
      \ matchgroup=tweeLinkDelim
      \ start=/\[\[/
      \ end=/\]\]/
      \ contains=tweeLinkArrow,tweeLinkPipe
      \ keepend

syntax match tweeLinkArrow /->\|<-/ contained
syntax match tweeLinkPipe  /|/     contained

" SugarCube-style macros: <<name ...>>  and <</name>>
syntax region tweeMacro
      \ matchgroup=tweeMacroDelim
      \ start=/<<\/\=/
      \ end=/>>/
      \ contains=tweeMacroName,tweeVariable,tweeString,tweeNumber
      \ keepend

syntax match tweeMacroName /<<\/\=\zs\w\+/ contained
syntax match tweeVariable  /[$]_ \@![A-Za-z_]\w*/ contained
syntax region tweeString
      \ start=/"/ skip=/\\"/ end=/"/ contained
syntax region tweeString
      \ start=/'/ skip=/\\'/ end=/'/ contained
syntax match tweeNumber /\<\d\+\%(\.\d\+\)\?\>/ contained

" Common SugarCube / Harlowe-ish keywords inside macros (optional)
syntax keyword tweeMacroKeyword
      \ contained
      \ if else elseif /if
      \ for /for
      \ switch case default /switch
      \ set unset
      \ print echo
      \ link button /link
      \ include display
      \ silently /silently
      \ nobr /nobr
      \ script /script
      \ widget /widget

" Basic wiki-style emphasis (Twine 1 / some formats)
syntax match tweeBold      /''.\{-}''/
syntax match tweeItalic    /\/\/.\{-}\/\//
syntax match tweeUnderline /__.\{-}__/

" Comments (SugarCube style /* */ and // )
syntax region tweeComment start=/\/\*/ end=/\*\// contains=@Spell
syntax match  tweeComment /\/\/.*$/ contains=@Spell

" HTML tags anywhere in normal content
" (html.vim already defines htmlTag etc.; cluster @tweeHTML brings them in)
syntax region tweePassageBody
      \ start=/^::.\{-}$/ms=e+1
      \ end=/^::/me=s-1
      \ contains=
      \   @tweeHTML,
      \   tweeLink,tweeMacro,tweeBold,tweeItalic,tweeUnderline,
      \   tweeComment,tweeVariable
      \ keepend

" ---------------------------------------------------------------------------
" Highlight links
" ---------------------------------------------------------------------------
hi def link tweeHeaderStart   Statement
hi def link tweePassageName   Title
hi def link tweeTagDelim      Delimiter
hi def link tweeTag           Type
hi def link tweeSpecialTag    Special
hi def link tweeMetaDelim     Delimiter

hi def link tweeLinkDelim     Operator
hi def link tweeLink          Underlined
hi def link tweeLinkArrow     Operator
hi def link tweeLinkPipe      Operator

hi def link tweeMacroDelim    Special
hi def link tweeMacroName     Function
hi def link tweeMacroKeyword  Keyword
hi def link tweeVariable      Identifier
hi def link tweeString        String
hi def link tweeNumber        Number

hi def link tweeBold          Bold
hi def link tweeItalic        Italic
hi def link tweeUnderline     Underlined
hi def link tweeComment       Comment

let b:current_syntax = 'twee'
