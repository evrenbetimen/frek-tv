/// Golden testleri için sahte kütüphane: ağa çıkmadan gerçekçi kanal listesi.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const samplePlaylist = '''
#EXTM3U
#EXTINF:-1 tvg-id="TRT1.tr@HD" group-title="General",TRT 1 (1080p)
http://ornek/trt1
#EXTINF:-1 tvg-id="TRTHaber.tr@HD" group-title="News",TRT Haber (1080p)
http://ornek/trthaber
#EXTINF:-1 tvg-id="ATV.tr@SD" group-title="News",ATV
http://ornek/atv
#EXTINF:-1 tvg-id="HaberTurk.tr@HD" group-title="News",Habertürk (720p)
http://ornek/haberturk
#EXTINF:-1 tvg-id="NTV.tr@HD" group-title="News",NTV (1080p)
http://ornek/ntv
#EXTINF:-1 tvg-id="CNNInternational.us@HD" group-title="News",CNN International (1080p)
http://ornek/cnn
#EXTINF:-1 tvg-id="SkyNews.gb@HD" group-title="News",Sky News (1080p)
http://ornek/skynews
#EXTINF:-1 tvg-id="TRTSpor.tr@HD" group-title="Sports",TRT Spor (1080p)
http://ornek/trtspor
#EXTINF:-1 tvg-id="beINSports1.tr@HD" group-title="Sports",beIN Sports 1 (1080p)
http://ornek/bein1
#EXTINF:-1 tvg-id="BeINSports4K.tr@4K" group-title="Sports",beIN Sports 4K
http://ornek/bein4k
#EXTINF:-1 tvg-id="Eurosport.de@HD" group-title="Sports",Eurosport 1 (720p)
http://ornek/eurosport
#EXTINF:-1 tvg-id="KanalD.tr@HD" group-title="Series",Kanal D (1080p)
http://ornek/kanald
#EXTINF:-1 tvg-id="ShowTV.tr@HD" group-title="Series",Show TV (1080p)
http://ornek/showtv
#EXTINF:-1 tvg-id="StarTV.tr@HD" group-title="Series",Star TV (1080p)
http://ornek/startv
#EXTINF:-1 tvg-id="FoxTV.tr@HD" group-title="Series",Fox 5, New York (1080p)
http://ornek/fox
#EXTINF:-1 tvg-id="Cagri.tr@HD" group-title="Series",Çağrı Televizyonu (1080p)
http://ornek/cagri
#EXTINF:-1 tvg-id="TRTCocuk.tr@HD" group-title="Kids",TRT Çocuk (1080p)
http://ornek/trtcocuk
#EXTINF:-1 tvg-id="CartoonNetwork.us@720p" group-title="Kids",Cartoon Network (720p)
http://ornek/cartoon
#EXTINF:-1 tvg-id="DisneyChannel.de@HD" group-title="Kids",Disney Channel (1080p)
http://ornek/disney
#EXTINF:-1 tvg-id="TRTMuzik.tr@HD" group-title="Music",TRT Müzik (1080p)
http://ornek/trtmuzik
#EXTINF:-1 tvg-id="MTV.us@HD" group-title="Music",MTV Live (1080p)
http://ornek/mtv
#EXTINF:-1 tvg-id="PowerTurk.tr@HD" group-title="Music",PowerTürk TV (1080p)
http://ornek/powerturk
#EXTINF:-1 tvg-id="Discovery.tr@HD" group-title="Documentary",Discovery Channel (1080p)
http://ornek/discovery
#EXTINF:-1 tvg-id="NatGeo.us@HD" group-title="Documentary",National Geographic (1080p)
http://ornek/natgeo
#EXTINF:-1 tvg-id="TRTBelgesel.tr@HD" group-title="Documentary",TRT Belgesel (1080p)
http://ornek/trtbelgesel
#EXTINF:-1 tvg-id="Arte.fr@HD" group-title="Culture",Arte (1080p)
http://ornek/arte
#EXTINF:-1 tvg-id="Kanald1.de@SD" group-title="Movies",Kino Welt (SD)
http://ornek/kinowelt
#EXTINF:-1 tvg-id="Cine5.tr@SD" group-title="Movies",Sinema TV (SD)
http://ornek/sinema
#EXTINF:-1 tvg-id="Anadolu.tr@SD" group-title="Undefined",Anadolu Yayın (480p)
http://ornek/anadolu
#EXTINF:-1 tvg-id="RadyoTurku.tr@SD" group-title="Radio",Radyo Türkü
http://ornek/radyoturku
''';

MockClient sampleClient() =>
    MockClient((request) async => http.Response.bytes(utf8.encode(samplePlaylist), 200));

class OfflineClient extends MockClient {
  OfflineClient() : super((request) async => http.Response('', 503));
}
