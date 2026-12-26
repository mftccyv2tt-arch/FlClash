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

  test('imports custom nodes without dropping protocol options', () {
    final config = readCustomProfileImport((
      bytes: utf8.encode(writeYaml({'proxies': definitions})),
      app: (
        capabilities: const CoreCapabilities.everything(),
        ruleBaseTargets: RuleTarget.baseTargetNames,
        profileLabels: {},
        providerNames: {},
        profileSources: {},
        ruleProviderLabels: {},
        ruleProviderSources: {},
        proxies: [],
        groupNames: {},
      ),
    ));
    expect(config.skipped, 0);
    expect(config.proxies, definitions);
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
