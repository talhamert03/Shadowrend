#!/usr/bin/env python3
"""AdMob (GoogleMobileAds) ve UMP gizlilik bildirimlerini (PrivacyInfo.xcprivacy) uygulamanınkiyle birleştirir.

Bu SDK'lar eklentiye (libshadow_apple) statik bağlandığı için kendi .framework'leri uygulamada yer almaz;
Apple'ın istediği bildirim içerikleri uygulamanın kendi PrivacyInfo.xcprivacy dosyasına eklenir.
Kullanım: merge_privacy.py <uygulama PrivacyInfo.xcprivacy> <sdk .xcframework>...
"""
import glob
import os
import plistlib
import sys


def load(p):
    with open(p, 'rb') as f:
        return plistlib.load(f)


def key_of(d):
    return repr(sorted((k, repr(v)) for k, v in d.items()))


def merge_list(dst, src, ident):
    have = {ident(x) for x in dst}
    for x in src:
        if ident(x) not in have:
            dst.append(x)
            have.add(ident(x))


def main():
    app_p = sys.argv[1]
    app = load(app_p) if os.path.exists(app_p) else {}
    srcs = []
    for xc in sys.argv[2:]:
        srcs += glob.glob(os.path.join(xc, 'ios-arm64', '*.framework', 'PrivacyInfo.xcprivacy'))
        srcs += glob.glob(os.path.join(xc, 'ios-arm64', '*.framework', '*.bundle', 'PrivacyInfo.xcprivacy'))
    for s in srcs:
        d = load(s)
        print('birleştiriliyor:', s)
        app['NSPrivacyTracking'] = bool(app.get('NSPrivacyTracking')) or bool(d.get('NSPrivacyTracking'))
        doms = app.setdefault('NSPrivacyTrackingDomains', [])
        for x in d.get('NSPrivacyTrackingDomains', []):
            if x not in doms:
                doms.append(x)
        merge_list(app.setdefault('NSPrivacyCollectedDataTypes', []), d.get('NSPrivacyCollectedDataTypes', []), key_of)
        apis = app.setdefault('NSPrivacyAccessedAPITypes', [])
        for a in d.get('NSPrivacyAccessedAPITypes', []):
            t = a.get('NSPrivacyAccessedAPIType')
            cur = next((x for x in apis if x.get('NSPrivacyAccessedAPIType') == t), None)
            if cur is None:
                apis.append(a)
            else:
                rs = cur.setdefault('NSPrivacyAccessedAPITypeReasons', [])
                for r in a.get('NSPrivacyAccessedAPITypeReasons', []):
                    if r not in rs:
                        rs.append(r)
    if not srcs:
        print('UYARI: SDK gizlilik bildirimi bulunamadı')
    with open(app_p, 'wb') as f:
        plistlib.dump(app, f)
    print('yazıldı:', app_p, '· izleme:', app.get('NSPrivacyTracking'), '· alan:', len(app.get('NSPrivacyTrackingDomains', [])),
          '· veri türü:', len(app.get('NSPrivacyCollectedDataTypes', [])))


if __name__ == '__main__':
    main()
