Pod::Spec.new do |s|
  s.name             = 'tahrir_ocr_native'
  s.version          = '1.0.0'
  s.summary          = 'Tahrir C++17 native page restoration & optical segmentation engine.'
  s.description      = 'Provides Sauvola binarization, projection deskew, and ink line/word blob segmentation via C ABI.'
  s.homepage         = 'https://github.com/mehmetfethioglu/tahrir-indir'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Akarworks' => 'akarbilisimteknolojileri@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'tahrir_ocr_native.h', 'tahrir_ocr_native.cpp'
  s.public_header_files = 'tahrir_ocr_native.h'
  s.ios.deployment_target = '15.5'
  s.libraries        = 'c++'
  s.pod_target_xcconfig = {
    'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17',
    'CLANG_CXX_LIBRARY' => 'libc++',
    'OTHER_CPLUSPLUSFLAGS' => '-O3',
    'STRIP_STYLE' => 'non-global',
  }
end
