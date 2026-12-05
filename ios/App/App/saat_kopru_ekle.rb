# 5 Ara (#10091): SaatKopru.swift (Apple Watch jeton köprüsü, WatchConnectivity) ana App hedefine eklenir.
# RavzaKopruVC bu sınıfı kaydeder; saat hedefi olmasa da derlenmeli. Tekrar çalışırsa hiçbir şey yapmaz.
require 'xcodeproj'
proj = Xcodeproj::Project.open(File.join(__dir__, '..', 'App.xcodeproj'))
app = proj.targets.find { |t| t.name == 'App' }
ag = proj.main_group.find_subpath('App', false)
if ag.files.any? { |f| f.path == 'SaatKopru.swift' }
  puts 'SaatKopru zaten var'; exit 0
end
app.add_file_references([ag.new_reference('SaatKopru.swift')])
app.add_system_framework('WatchConnectivity')
proj.save
puts 'SaatKopru eklendi'
