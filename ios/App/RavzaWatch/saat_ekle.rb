# Ravza iOS: RavzaWatch (watchOS 10+) ve RavzaWatchKomplikasyon (WidgetKit) hedeflerini Xcode projesine ekler.
# Tekrar calisirsa hicbir sey yapmaz. Imza: SAAT_PROFIL + SAAT_KOMP_PROFIL + TEAM_ID varsa elle imza.
require 'xcodeproj'
require 'pathname'

proj_yol = [
  File.expand_path('App.xcodeproj', Dir.pwd),
  File.expand_path('ios/App/App.xcodeproj', Dir.pwd),
  File.expand_path('../../ios/App/App.xcodeproj', __dir__)
].find { |y| File.exist?(y) } || abort('App.xcodeproj bulunamadi')

ios_app_dir = File.dirname(proj_yol)
proj = Xcodeproj::Project.open(proj_yol)

if proj.targets.any? { |t| t.name == 'RavzaWatch' }
  puts 'RavzaWatch zaten var'
  exit 0
end

app = proj.targets.find { |t| t.name == 'App' } || abort('App hedefi bulunamadi')
ag = proj.main_group.find_subpath('App', false)
if ag && File.exist?(File.join(ios_app_dir, 'App', 'SaatKopru.swift'))
  unless ag.files.any? { |f| f.path == 'SaatKopru.swift' }
    app.add_file_references([ag.new_reference('SaatKopru.swift')])
  end
end

yerel_watch = File.join(ios_app_dir, 'RavzaWatch')
watch_kok = File.exist?(yerel_watch) ? ios_app_dir : File.expand_path(__dir__)
rel = ->(yol) { Pathname.new(yol).relative_path_from(Pathname.new(ios_app_dir)).to_s }

watch_dizin = File.join(watch_kok, 'RavzaWatch')
komp_dizin = File.join(watch_kok, 'RavzaWatchKomplikasyon')
watch_rel = rel.call(watch_dizin)
komp_rel = rel.call(komp_dizin)

# 5 Ara: watchapp2 (eski WatchKit uzantılı tür) Xcode 26'da iOS platformunda çözülemiyor → modern tek hedefli watchOS uygulaması
watch_app = proj.new_target(:application, 'RavzaWatch', :watchos, '10.0')
watch_grup = proj.main_group.find_subpath('RavzaWatch', true)
watch_grup.set_source_tree('<group>')
watch_grup.set_path(watch_rel)

saat_dosyalari = %w[RavzaWatchApp.swift Tesbih.swift Api.swift Baglanti.swift Kible.swift Dil.swift]
saat_refs = saat_dosyalari.map { |ad| watch_grup.new_reference(ad) }
watch_grup.new_reference('Info.plist')
watch_app.add_file_references(saat_refs)
watch_app.add_system_framework(%w[SwiftUI WatchConnectivity CoreLocation Network WidgetKit])

a = app.build_configurations.first.build_settings
watch_app.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.ibrahimaktas.ravza.watchkitapp'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = "#{watch_rel}/Info.plist"
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_VERSION'] = '5.0'
  s['WATCHOS_DEPLOYMENT_TARGET'] = '10.0'
  s['SDKROOT'] = 'watchos'
  s['TARGETED_DEVICE_FAMILY'] = '4'
  s['SUPPORTS_MACCATALYST'] = 'NO'
  s['MARKETING_VERSION'] = a['MARKETING_VERSION']
  s['CURRENT_PROJECT_VERSION'] = a['CURRENT_PROJECT_VERSION']
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks']
  s['DEVELOPMENT_LANGUAGE'] = 'tr'
  if ENV['SAAT_PROFIL'] && !ENV['SAAT_PROFIL'].empty?
    s['CODE_SIGN_STYLE'] = 'Manual'
    s['DEVELOPMENT_TEAM'] = ENV['TEAM_ID']
    s['PROVISIONING_PROFILE_SPECIFIER'] = ENV['SAAT_PROFIL']
    s['CODE_SIGN_IDENTITY'] = 'iPhone Distribution'
  end
end

komp = proj.new_target(:app_extension, 'RavzaWatchKomplikasyon', :watchos, '10.0')
komp_grup = proj.main_group.find_subpath('RavzaWatchKomplikasyon', true)
komp_grup.set_source_tree('<group>')
komp_grup.set_path(komp_rel)

komp_kaynak = komp_grup.new_reference('RavzaWatchKomplikasyon.swift')
komp_grup.new_reference('Info.plist')
ortak_refs = saat_refs.select { |r| r.path == 'Api.swift' || r.path == 'Dil.swift' }
komp.add_file_references([komp_kaynak] + ortak_refs)
komp.add_system_framework(%w[WidgetKit SwiftUI])

komp.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.ibrahimaktas.ravza.watchkitapp.komplikasyon'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = "#{komp_rel}/Info.plist"
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_VERSION'] = '5.0'
  s['WATCHOS_DEPLOYMENT_TARGET'] = '10.0'
  s['SDKROOT'] = 'watchos'
  s['TARGETED_DEVICE_FAMILY'] = '4'
  s['SUPPORTS_MACCATALYST'] = 'NO'
  s['MARKETING_VERSION'] = a['MARKETING_VERSION']
  s['CURRENT_PROJECT_VERSION'] = a['CURRENT_PROJECT_VERSION']
  s['SKIP_INSTALL'] = 'YES'
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['DEVELOPMENT_LANGUAGE'] = 'tr'
  if ENV['SAAT_KOMP_PROFIL'] && !ENV['SAAT_KOMP_PROFIL'].empty?
    s['CODE_SIGN_STYLE'] = 'Manual'
    s['DEVELOPMENT_TEAM'] = ENV['TEAM_ID']
    s['PROVISIONING_PROFILE_SPECIFIER'] = ENV['SAAT_KOMP_PROFIL']
    s['CODE_SIGN_IDENTITY'] = 'iPhone Distribution'
  end
end

komp_gom = watch_app.new_copy_files_build_phase('Embed Foundation Extensions')
komp_gom.symbol_dst_subfolder_spec = :plug_ins
kbf = komp_gom.add_file_reference(komp.product_reference, true)
kbf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
watch_app.add_dependency(komp)

watch_gom = app.new_copy_files_build_phase('Embed Watch Content')
# xcodeproj gem'de :products sembolü yok; Xcode'un "Products Directory" değeri '16' (Embed Watch Content standardı).
watch_gom.dst_subfolder_spec = '16'
watch_gom.dst_path = '$(CONTENTS_FOLDER_PATH)/Watch'
wbf = watch_gom.add_file_reference(watch_app.product_reference, true)
wbf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
app.add_dependency(watch_app)

proj.save
puts "RavzaWatch ve RavzaWatchKomplikasyon eklendi (#{a['MARKETING_VERSION']} / #{a['CURRENT_PROJECT_VERSION']})"
