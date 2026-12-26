import 'dart:convert';

import 'package:fl_clash/common/yaml_writer.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/custom_profile_import.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final definitions = [
    {
      'name': 'CN2',
      'type': 'qyproxy',
      'server': 'node.example',
      'port': 7025,
      'role': 'cn2_download',
      'username': 'user',
      'password': 'secret',
      'sn': 'device',
      'game-id': 456,
      'server-id': 123,
      'game-area': 'hk',
    },
    {
      'name': 'UU',
      'type': 'uusni',
      'server': '203.0.113.10',
      'port': 5556,
      'obfs-key': 0,
      'sni-crypt': false,
      'udp': false,
    },
    {
      'name': 'VK',
      'type': 'vk-s6',
      'server': '203.0.113.10',
      'port': 8050,
      'port-end': 8150,
      'username': 'user',
      'password': 'secret',
    },
    {
      'name': 'CMCC',
      'type': 'socks5',
      'server': 'node.example',
      'port': 1080,
      'username': 'user',
      'password': 'secret',
      'cmcc-auth-method': '0x82',
      'udp': true,
    },
  ];

  CustomProfileImport read(
    List<Map<String, dynamic>> nodes, {
    List<Map<String, dynamic>> existing = const [],
  }) {
    final document = {
      'proxies': nodes,
      'proxy-groups': [
        {
          'name': 'Group',
          'type': 'select',
          'proxies': [for (final node in nodes) node['name']],
        },
      ],
    };
    return readCustomProfileImport((
      bytes: utf8.encode(writeYaml(document)),
      app: (
        capabilities: const CoreCapabilities.everything(),
        ruleBaseTargets: RuleTarget.baseTargetNames,
        profileLabels: {},
        providerNames: {},
        profileSources: {},
        ruleProviderLabels: {},
        ruleProviderSources: {},
        proxies: existing,
        groupNames: {},
      ),
    ));
  }

  test('imports custom nodes without dropping protocol options', () {
    final config = read(definitions);
    expect(config.skipped, 0);
    expect(config.proxies, definitions);
  });

  test('unchanged custom nodes keep their names on re-import', () {
    final config = read(definitions, existing: definitions);
    expect(config.proxies, isEmpty);
    expect(config.proxyGroups.single.proxies, ['CN2', 'UU', 'VK', 'CMCC']);
  });

  for (final (index, field, value) in <(int, String, Object)>[
    (0, 'role', 'cn2'),
    (0, 'game-id', 789),
    (0, 'server-id', 987),
    (0, 'game-area', 'us'),
    (1, 'obfs-key', 42),
    (2, 'port-end', 8100),
    (3, 'cmcc-auth-method', '0x80'),
    (3, 'udp', false),
  ]) {
    test('a changed $field gets a separate node and group reference', () {
      final old = definitions[index];
      final next = {...old, field: value};
      final config = read([next], existing: [old]);
      final name = '${old['name']}-01';
      expect(config.proxies.single, {...next, 'name': name});
      expect(config.proxyGroups.single.proxies, [name]);
    });
  }

  test('ordinary SOCKS5 and CMCC stay distinct in either order', () {
    final cmcc = definitions[3];
    final plain = {...cmcc}..remove('cmcc-auth-method');
    for (final (old, next) in [(plain, cmcc), (cmcc, plain)]) {
      final config = read([next], existing: [old]);
      expect(config.proxies.single, {...next, 'name': 'CMCC-01'});
      expect(config.proxyGroups.single.proxies, ['CMCC-01']);
    }
  });

  for (final definition in definitions) {
    test('${definition['type']} keeps all protocol fields through backup', () {
      final proxy = CustomProxy(id: 1, definition: definition);
      final restored = CustomProxy.fromJson(
        jsonDecode(jsonEncode(proxy.toJson())) as Map<String, dynamic>,
      );
      expect(restored.definition, definition);
      expect(customProxyTypes, contains(proxy.type));
    });
  }

  test('UU zero key and false encryption remain explicit required values', () {
    final proxy = CustomProxy(id: 1, definition: definitions[1]);
    expect(proxy.requiredKeys, containsAll(['obfs-key', 'sni-crypt']));
    expect(
      proxy.fields,
      containsAll([ProxyField.obfsKey, ProxyField.sniCrypt]),
    );
    expect(proxy.definition['obfs-key'], 0);
    expect(proxy.definition['sni-crypt'], false);
  });
}
