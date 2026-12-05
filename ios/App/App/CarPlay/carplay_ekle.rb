#!/usr/bin/env ruby
# frozen_string_literal: true

require 'xcodeproj'

CARPLAY_DIZINI = File.expand_path(__dir__)
APP_DIZINI = File.expand_path('..', CARPLAY_DIZINI)
PROJE_DIZINI = File.expand_path('..', APP_DIZINI)
PROJE_YOLU = File.join(PROJE_DIZINI, 'App.xcodeproj')

proje = Xcodeproj::Project.open(PROJE_YOLU)
hedef = proje.targets.find { |t| t.name == 'App' }
abort("Hata: 'App' hedefi bulunamadi: #{PROJE_YOLU}") unless hedef

proje_degisti = false

app_grubu = proje.main_group.children.find { |c| c.isa == 'PBXGroup' && (c.name == 'App' || c.path == 'App') }
unless app_grubu
  app_grubu = proje.main_group.new_group('App', 'App')
  proje_degisti = true
end

carplay_grubu = app_grubu.children.find { |c| c.isa == 'PBXGroup' && (c.name == 'CarPlay' || c.path == 'CarPlay') }
unless carplay_grubu
  carplay_yol = app_grubu.path.to_s.empty? ? 'App/CarPlay' : 'CarPlay'
  carplay_grubu = app_grubu.new_group('CarPlay', carplay_yol)
  proje_degisti = true
end

kaynak_fazi = hedef.source_build_phase

%w[
  RavzaCarPlaySahne.swift
  KuranCalar.swift
  TesbihKuyruk.swift
].each do |dosya_adi|
  tam_yol = File.join(CARPLAY_DIZINI, dosya_adi)
  dosya_ref = carplay_grubu.files.find do |f|
    f.real_path.to_s == tam_yol || File.basename(f.path.to_s) == dosya_adi
  end
  dosya_ref ||= proje.files.find { |f| f.real_path.to_s == tam_yol }

  unless dosya_ref
    dosya_ref = carplay_grubu.new_file(dosya_adi)
    proje_degisti = true
  end

  fazda_mi = kaynak_fazi.files_references.any? do |ref|
    ref == dosya_ref || ref.real_path.to_s == tam_yol
  end

  unless fazda_mi
    kaynak_fazi.add_file_reference(dosya_ref, true)
    proje_degisti = true
  end
end

cerceve_grubu = proje.frameworks_group
cerceve_fazi = hedef.frameworks_build_phase

%w[CarPlay MediaPlayer AVFoundation Network].each do |ad|
  cerceve_adi = "#{ad}.framework"
  sdk_yolu = "System/Library/Frameworks/#{cerceve_adi}"

  cerceve_ref = cerceve_grubu.files.find do |f|
    f.name == cerceve_adi || f.path.to_s == sdk_yolu || f.path.to_s.end_with?("/#{cerceve_adi}")
  end

  unless cerceve_ref
    cerceve_ref = cerceve_grubu.new_file(sdk_yolu, :sdk_root)
    cerceve_ref.name = cerceve_adi
    proje_degisti = true
  end

  fazda_mi = cerceve_fazi.files_references.any? do |ref|
    ref == cerceve_ref || ref.name == cerceve_adi || ref.path.to_s.end_with?("/#{cerceve_adi}")
  end

  unless fazda_mi
    cerceve_fazi.add_file_reference(cerceve_ref, true)
    proje_degisti = true
  end
end

info_plist_yolu = File.join(APP_DIZINI, 'Info.plist')
if File.exist?(info_plist_yolu)
  plist = Xcodeproj::Plist.read_from_path(info_plist_yolu)
  plist_degisti = false

  manifest = plist['UIApplicationSceneManifest']
  unless manifest.is_a?(Hash)
    manifest = {}
    plist['UIApplicationSceneManifest'] = manifest
    plist_degisti = true
  end

  if manifest['UIApplicationSupportsMultipleScenes'] != true
    manifest['UIApplicationSupportsMultipleScenes'] = true
    plist_degisti = true
  end

  konfigler = manifest['UISceneConfigurations']
  unless konfigler.is_a?(Hash)
    konfigler = {}
    manifest['UISceneConfigurations'] = konfigler
    plist_degisti = true
  end

  carplay_sahneler = konfigler['CPTemplateApplicationSceneSessionRoleApplication']
  unless carplay_sahneler.is_a?(Array)
    carplay_sahneler = []
    konfigler['CPTemplateApplicationSceneSessionRoleApplication'] = carplay_sahneler
    plist_degisti = true
  end

  hedef_sahne = {
    'UISceneConfigurationName' => 'CarPlay',
    'UISceneDelegateClassName' => '$(PRODUCT_MODULE_NAME).RavzaCarPlaySahne'
  }

  sahne_var_mi = carplay_sahneler.any? do |sahne|
    sahne.is_a?(Hash) &&
      sahne['UISceneConfigurationName'] == hedef_sahne['UISceneConfigurationName'] &&
      sahne['UISceneDelegateClassName'] == hedef_sahne['UISceneDelegateClassName']
  end

  unless sahne_var_mi
    carplay_sahneler << hedef_sahne
    plist_degisti = true
  end

  Xcodeproj::Plist.write_to_path(plist, info_plist_yolu) if plist_degisti
end

if ENV['CARPLAY_IZIN'] == 'evet'
  ayar_entitlements = hedef.build_configurations
    .map { |c| c.build_settings['CODE_SIGN_ENTITLEMENTS'] }
    .compact
    .reject(&:empty?)
    .first

  goreli_entitlements = ayar_entitlements || 'App/App.entitlements'
  temiz_goreli = goreli_entitlements.sub(/\A\$\(SRCROOT\)\/?/, '')
  entitlements_yolu = File.join(PROJE_DIZINI, temiz_goreli)

  entitlements = File.exist?(entitlements_yolu) ? Xcodeproj::Plist.read_from_path(entitlements_yolu) : {}
  entitlements_degisti = !File.exist?(entitlements_yolu)

  if entitlements['com.apple.developer.carplay-audio'] != true
    entitlements['com.apple.developer.carplay-audio'] = true
    entitlements_degisti = true
  end

  Xcodeproj::Plist.write_to_path(entitlements, entitlements_yolu) if entitlements_degisti

  unless app_grubu.files.any? { |f| f.real_path.to_s == entitlements_yolu }
    app_grubu.new_file(File.basename(entitlements_yolu))
    proje_degisti = true
  end

  hedef.build_configurations.each do |konfig|
    mevcut = konfig.build_settings['CODE_SIGN_ENTITLEMENTS']
    if mevcut.nil? || mevcut.empty?
      konfig.build_settings['CODE_SIGN_ENTITLEMENTS'] = goreli_entitlements
      proje_degisti = true
    end
  end
end

proje.save if proje_degisti
