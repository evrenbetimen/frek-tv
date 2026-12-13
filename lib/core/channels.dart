/// Ham M3U kayıtlarını arayüz kanallarına dönüştürür.
library;

import 'catalog.dart';
import 'clean_name.dart';
import 'm3u_parser.dart';
import 'models.dart';
import 'text.dart';

List<Channel> buildChannels(List<M3uEntry> entries) {
  final channels = <Channel>[];
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final clean = cleanName(entry.name);
    final country = countryCode(entry.tvgId);
    final search = norm(
      [
        clean.name,
        entry.group,
        entry.tvgName,
        countryName(country),
        clean.quality,
        clean.note,
      ].join(' '),
    );
    channels.add(
      Channel(
        index: i,
        name: clean.name,
        url: entry.url,
        logo: entry.logo,
        group: entry.group,
        tvgId: entry.tvgId,
        tvgName: entry.tvgName,
        userAgent: entry.userAgent,
        quality: clean.quality,
        note: clean.note,
        country: country,
        searchText: search,
      ),
    );
  }
  return channels;
}

List<Channel> parseChannels(String? text) => buildChannels(parseM3u(text));
