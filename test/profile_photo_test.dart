import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/features/auth/domain/auth_repository.dart';
import 'package:watchvault/features/profile/data/local_profile_photo.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_catalog_repository.dart';

const _first = AuthAccount(uid: 'a', email: 'a@example.com');
const _second = AuthAccount(uid: 'b', email: 'b@example.com');

const _image =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a5XQAAAAASUVORK5CYII=';

void main() {
  testWidgets(
    'profile photo survives remount and stays scoped to the account',
    (tester) async {
      final auth = FakeAuthRepository(account: _first);
      addTearDown(() {
        auth.updates.close();
      });
      final stored = {'a': base64Decode(_image)};
      final reads = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        LocalProfilePhoto.channel,
        (call) async {
          final uid = (call.arguments as Map)['uid'] as String;
          reads.add(uid);
          return stored[uid];
        },
      );
      Future<void> openProfile() async {
        await tester.pumpWidget(
          WatchVaultApp(authRepository: auth, catalog: FakeCatalogRepository()),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile').last);
        await tester.pumpAndSettle();
      }

      await openProfile();
      expect(find.bySemanticsLabel('Profile photo'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openProfile();
      expect(find.bySemanticsLabel('Profile photo'), findsOneWidget);
      expect(reads, ['a', 'a']);

      auth.updates.add(_second);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Profile photo'), findsNothing);
      expect(reads.last, 'b');
      auth.updates.add(null);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Edit profile photo'), findsNothing);
      expect(reads.last, 'b');
      auth.updates.add(_first);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Profile photo'), findsOneWidget);
    },
  );

  testWidgets(
    'crop preview replaces a corrupt photo, then removal restores fallback',
    (tester) async {
      final auth = FakeAuthRepository(account: _first);
      addTearDown(() {
        auth.updates.close();
      });
      var stored = Uint8List.fromList([1, 2, 3]);
      final galleryPhoto = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xff974d32), BlendMode.src);
        canvas.drawRect(
          const Rect.fromLTWH(24, 12, 110, 110),
          Paint()..color = const Color(0xffe2ac6c),
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(200, 140);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        picture.dispose();
        return bytes!.buffer.asUint8List();
      });
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        LocalProfilePhoto.channel,
        (call) async {
          if (call.method == 'pick') return galleryPhoto;
          final args = call.arguments as Map;
          expect(args['uid'], 'a');
          switch (call.method) {
            case 'read':
              return stored.isEmpty ? null : stored;
            case 'save':
              stored = args['bytes'] as Uint8List;
              expect(stored[0], 137);
            case 'remove':
              stored = Uint8List(0);
          }
          return null;
        },
      );
      final capture = const bool.fromEnvironment('CAPTURE_PROFILE_PHOTO');
      if (capture) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      }
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('profile-photo-capture'),
          child: WatchVaultApp(
            authRepository: auth,
            catalog: FakeCatalogRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.person_outline_rounded), findsWidgets);

      await tester.tap(find.byTooltip('Edit profile photo'));
      await tester.pumpAndSettle();
      expect(find.text('Stored on this device only.'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Replace photo'));
        await tester.pump(const Duration(milliseconds: 450));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(find.text('Crop profile photo'), findsOneWidget);
      if (capture) await _snapshot(tester, 'profile-photo-crop');
      await tester.runAsync(() async {
        await tester.tap(find.text('Save photo'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(stored.length, greaterThan(3));
      if (capture) await _snapshot(tester, 'profile-photo-saved');
      await tester.tap(find.byTooltip('Edit profile photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      expect(stored, isEmpty);
      expect(find.bySemanticsLabel('Profile photo'), findsNothing);
    },
  );
}

Future<void> _snapshot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('profile-photo-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/test-captures');
    await dir.create(recursive: true);
    await File('${dir.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
