# 30 Kas iOS 1.0.12: RavzaYuzukAktivite.swift (Live Activity attributes) HEM App HEM RavzaWidgets hedefine eklenir.
# Tekrar çalışırsa bir şey yapmaz. widget_ekle.rb'den SONRA çalışır (RavzaWidgets hedefi var olmalı).
require 'xcodeproj'
proj = Xcodeproj::Project.open(File.join(__dir__, '..', 'App.xcodeproj'))
app = proj.targets.find { |t| t.name == 'App' }
ext = proj.targets.find { |t| t.name == 'RavzaWidgets' }
abort 'RavzaWidgets hedefi yok' unless ext
ag = proj.main_group.find_subpath('App', false)
ref = ag.files.find { |f| f.path == 'RavzaYuzukAktivite.swift' } || ag.new_reference('RavzaYuzukAktivite.swift')
[app, ext].each do |t|
  next if t.source_build_phase.files_references.include?(ref)
  t.add_file_references([ref])
end
ext.add_system_framework(%w[ActivityKit]) rescue nil
proj.save
puts 'RavzaYuzukAktivite eklendi (App + RavzaWidgets)'
