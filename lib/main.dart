import 'now_playing_panel.dart';
import 'playback_queue_panel.dart';
import 'local_music_library.dart';
import 'core/local_music_source.dart';
import 'library_search.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_info_analyzer.dart';
import 'artwork_image_cache.dart';
import 'now_playing_share_artwork.dart';
import 'music_audio_handler.dart';
import 'lyrics_panel.dart';
import 'lyrics_editor_page.dart';
import 'lyrics_search_page.dart';
import 'lyrics_preferences.dart';
import 'player_settings_page.dart';
import 'player_utility_painter.dart';
import 'player_artwork_background.dart';
import 'down_swipe_back.dart';
import 'service_diagnostic_logger.dart';

// Apache-2.0 text from the audited Android archive copies (phase 6).
// Coordinates reflect run 46269402224 POM declarations, including graph-only
// entries; final release inventory and component-specific notices need review.
const _androidApacheCoordinates = <String>[
  'androidx.activity:activity-ktx:1.9.0',
  'androidx.activity:activity:1.9.0',
  'androidx.annotation:annotation-experimental:1.4.1',
  'androidx.annotation:annotation-jvm:1.11.0',
  'androidx.annotation:annotation:1.11.0',
  'androidx.appcompat:appcompat-resources:1.1.0',
  'androidx.appcompat:appcompat:1.1.0',
  'androidx.arch.core:core-common:2.2.0',
  'androidx.arch.core:core-runtime:2.2.0',
  'androidx.asynclayoutinflater:asynclayoutinflater:1.0.0',
  'androidx.browser:browser:1.9.0',
  'androidx.collection:collection-jvm:1.4.2',
  'androidx.collection:collection-ktx:1.4.2',
  'androidx.collection:collection:1.4.2',
  'androidx.concurrent:concurrent-futures:1.1.0',
  'androidx.coordinatorlayout:coordinatorlayout:1.0.0',
  'androidx.core:core-ktx:1.18.0',
  'androidx.core:core-viewtree:1.0.0',
  'androidx.core:core:1.18.0',
  'androidx.cursoradapter:cursoradapter:1.0.0',
  'androidx.customview:customview:1.1.0',
  'androidx.datastore:datastore-android:1.2.1',
  'androidx.datastore:datastore-core-android:1.2.1',
  'androidx.datastore:datastore-core-okio-jvm:1.2.1',
  'androidx.datastore:datastore-core-okio:1.2.1',
  'androidx.datastore:datastore-core:1.2.1',
  'androidx.datastore:datastore-preferences-android:1.2.1',
  'androidx.datastore:datastore-preferences-core-android:1.2.1',
  'androidx.datastore:datastore-preferences-core:1.2.1',
  'androidx.datastore:datastore-preferences-proto:1.2.1',
  'androidx.datastore:datastore-preferences:1.2.1',
  'androidx.datastore:datastore:1.2.1',
  'androidx.documentfile:documentfile:1.0.0',
  'androidx.drawerlayout:drawerlayout:1.0.0',
  'androidx.exifinterface:exifinterface:1.4.1',
  'androidx.fragment:fragment-ktx:1.7.1',
  'androidx.fragment:fragment:1.7.1',
  'androidx.interpolator:interpolator:1.0.0',
  'androidx.legacy:legacy-support-core-ui:1.0.0',
  'androidx.legacy:legacy-support-core-utils:1.0.0',
  'androidx.lifecycle:lifecycle-common-java8:2.10.0',
  'androidx.lifecycle:lifecycle-common-jvm:2.10.0',
  'androidx.lifecycle:lifecycle-common:2.10.0',
  'androidx.lifecycle:lifecycle-livedata-core-ktx:2.10.0',
  'androidx.lifecycle:lifecycle-livedata-core:2.10.0',
  'androidx.lifecycle:lifecycle-livedata:2.10.0',
  'androidx.lifecycle:lifecycle-process:2.10.0',
  'androidx.lifecycle:lifecycle-runtime-android:2.10.0',
  'androidx.lifecycle:lifecycle-runtime-ktx-android:2.10.0',
  'androidx.lifecycle:lifecycle-runtime-ktx:2.10.0',
  'androidx.lifecycle:lifecycle-runtime:2.10.0',
  'androidx.lifecycle:lifecycle-viewmodel-android:2.10.0',
  'androidx.lifecycle:lifecycle-viewmodel-ktx:2.10.0',
  'androidx.lifecycle:lifecycle-viewmodel-savedstate-android:2.10.0',
  'androidx.lifecycle:lifecycle-viewmodel-savedstate:2.10.0',
  'androidx.lifecycle:lifecycle-viewmodel:2.10.0',
  'androidx.loader:loader:1.0.0',
  'androidx.localbroadcastmanager:localbroadcastmanager:1.0.0',
  'androidx.media3:media3-common:1.4.1',
  'androidx.media3:media3-container:1.4.1',
  'androidx.media3:media3-database:1.4.1',
  'androidx.media3:media3-datasource:1.4.1',
  'androidx.media3:media3-decoder:1.4.1',
  'androidx.media3:media3-exoplayer-dash:1.4.1',
  'androidx.media3:media3-exoplayer-hls:1.4.1',
  'androidx.media3:media3-exoplayer-smoothstreaming:1.4.1',
  'androidx.media3:media3-exoplayer:1.4.1',
  'androidx.media3:media3-extractor:1.4.1',
  'androidx.media:media:1.7.0',
  'androidx.preference:preference:1.2.1',
  'androidx.print:print:1.0.0',
  'androidx.profileinstaller:profileinstaller:1.4.0',
  'androidx.recyclerview:recyclerview:1.0.0',
  'androidx.savedstate:savedstate-android:1.4.0',
  'androidx.savedstate:savedstate-ktx:1.4.0',
  'androidx.savedstate:savedstate:1.4.0',
  'androidx.slidingpanelayout:slidingpanelayout:1.2.0',
  'androidx.startup:startup-runtime:1.1.1',
  'androidx.swiperefreshlayout:swiperefreshlayout:1.0.0',
  'androidx.tracing:tracing:1.2.0',
  'androidx.transition:transition:1.4.1',
  'androidx.vectordrawable:vectordrawable-animated:1.1.0',
  'androidx.vectordrawable:vectordrawable:1.1.0',
  'androidx.versionedparcelable:versionedparcelable:1.1.1',
  'androidx.viewpager:viewpager:1.0.0',
  'androidx.window.extensions.core:core:1.0.0',
  'androidx.window:window-java:1.2.0',
  'androidx.window:window:1.2.0',
  'com.getkeepsafe.relinker:relinker:1.4.5',
  'com.google.guava:failureaccess:1.0.2',
  'com.google.guava:guava:33.0.0-android',
  'com.google.guava:listenablefuture:9999.0-empty-to-avoid-conflict-with-guava',
  'com.squareup.okio:okio-jvm:3.9.1',
  'com.squareup.okio:okio:3.9.1',
  'org.jetbrains.kotlin:kotlin-stdlib:2.4.0',
  'org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0',
  'org.jetbrains.kotlinx:kotlinx-coroutines-bom:1.11.0',
  'org.jetbrains.kotlinx:kotlinx-coroutines-core-jvm:1.11.0',
  'org.jetbrains.kotlinx:kotlinx-coroutines-core:1.11.0',
  'org.jetbrains.kotlinx:kotlinx-serialization-bom:1.7.3',
  'org.jetbrains.kotlinx:kotlinx-serialization-core-jvm:1.7.3',
  'org.jetbrains.kotlinx:kotlinx-serialization-core:1.7.3',
  'org.jetbrains.kotlinx:kotlinx-serialization-json-jvm:1.7.3',
  'org.jetbrains.kotlinx:kotlinx-serialization-json:1.7.3',
  'org.jetbrains:annotations:23.0.0',
  'org.jspecify:jspecify:1.0.0',
];
const _androidApacheLicense = r'''
                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS

''';

// Verbatim upstream protobuf v28.2 LICENSE; see licenses/android/.
const _dataStoreProtobufLicense = r'''Copyright 2008 Google Inc.  All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are
met:

    * Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above
copyright notice, this list of conditions and the following disclaimer
in the documentation and/or other materials provided with the
distribution.
    * Neither the name of Google Inc. nor the names of its
contributors may be used to endorse or promote products derived from
this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

Code generated by the Protocol Buffer compiler is owned by the owner
of the input file used when generating it.  This code is not
standalone and requires a support library to be linked with it.  This
support library is itself covered by the above license.
''';

late MusicAudioHandler _audioHandler;


// Supplemental package notices from audited phase-4 originals.
void _registerDartSupplementalLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['archive 4.7.1 / LICENSE-other.md'],
      r'''Some code has been derived from the following projects:

zlib/inflate:
JavaScript Zlib Library, https://github.com/imaya/zlib.js
The MIT License
Copyright (c) 2012 imaya

zlib/deflate:
Java JZLib Library, http://www.jcraft.com/jzlib/
Copyright (c) 2000-2011 ymnk, JCraft,Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

    1. Redistributions of source code must retain the above copyright notice,
       this list of conditions and the following disclaimer.
  
    2. Redistributions in binary form must reproduce the above copyright 
       notice, this list of conditions and the following disclaimer in 
       the documentation and/or other materials provided with the distribution.
  
    3. The names of the authors may not be used to endorse or promote products
       derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED ``AS IS'' AND ANY EXPRESSED OR IMPLIED WARRANTIES,
INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL JCRAFT,
INC. OR ANY CONTRIBUTORS TO THIS SOFTWARE BE LIABLE FOR ANY DIRECT, INDIRECT,
INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,
OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

bzip2:
This program, "bzip2", the associated library "libbzip2", and all
documentation, are copyright (C) 1996-2010 Julian R Seward.  All
rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

1. Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

2. The origin of this software must not be misrepresented; you must
   not claim that you wrote the original software.  If you use this
   software in a product, an acknowledgment in the product
   documentation would be appreciated but is not required.

3. Altered source versions must be plainly marked as such, and must
   not be misrepresented as being the original software.

4. The name of the author may not be used to endorse or promote
   products derived from this software without specific prior written
   permission.

THIS SOFTWARE IS PROVIDED BY THE AUTHOR ``AS IS'' AND ANY EXPRESS
OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED.  IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

Julian Seward, jseward@bzip.org
bzip2/libbzip2 version 1.0.6 of 6 September 2010

crc32 (Chorba algorithm, https://arxiv.org/abs/2412.16398):
zlib-ng, https://github.com/zlib-ng/zlib-ng, crc32_chorba_c.c
(C) 1995-2024 Jean-loup Gailly and Mark Adler

This software is provided 'as-is', without any express or implied
warranty. In no event will the authors be held liable for any damages
arising from the use of this software.

Permission is granted to anyone to use this software for any purpose,
including commercial applications, and to alter it and redistribute it
freely, subject to the following restrictions:

1. The origin of this software must not be misrepresented; you must not
   claim that you wrote the original software. If you use this software
   in a product, an acknowledgment in the product documentation would be
   appreciated but is not required.

2. Altered source versions must be plainly marked as such, and must not be
   misrepresented as being the original software.

3. This notice may not be removed or altered from any source distribution.

zstd and xxh64:
Zstandard 1.5.7, https://github.com/facebook/zstd, including lib/common/xxhash.h
Copyright (c) Meta Platforms, Inc. and affiliates. All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

 * Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

 * Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

 * Neither the name Facebook, nor Meta, nor the names of its contributors may
   be used to endorse or promote products derived from this software without
   specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['characters 1.4.1 / third_party/Unicode_Consortium/UNICODE_LICENSE.txt'],
      r'''UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2024 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['image 4.13.1 / LICENSE-other.md'],
      r'''Parts of the Image library were ported from the following sources:

==============================================================================

The JPEG encoder/decoder code is derived from the following:
https://github.com/notmasteryet/jpgjs
Copyright (C) 2011 notmasteryet

Contributors: Yury Delendik <ydelendik@mozilla.com>
Brendan Dahl <bdahl@mozilla.com>

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

==============================================================================

The WebP encoder/decoder code is derived from the following:
http://git.chromium.org/gitweb/?p=webm/libwebp.git
Copyright (c) 2010, Google Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are
met:

    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.

    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in
      the documentation and/or other materials provided with the
      distribution.

    * Neither the name of Google nor the names of its contributors may
      be used to endorse or promote products derived from this software
      without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
  
==============================================================================

The TIFF decoder code is derived from the following:
Apache Batik
http://svn.apache.org/repos/asf/xmlgraphics/batik/trunk
Copyright 1999-2007 The Apache Software Foundation
Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

==============================================================================

The OpenEXR decoder is derived in part from the OpenEXR library:

Copyright (c) 2002-2011, Industrial Light & Magic, a division of
Lucasfilm Entertainment Company Ltd. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:


Redistributions of source code must retain the above copyright notice, this
list of conditions and the following disclaimer.
Redistributions in binary form must reproduce the above copyright notice, this
list of conditions and the following disclaimer in the documentation and/or
other materials provided with the distribution.
Neither the name of Industrial Light & Magic nor the names of its contributors
may be used to endorse or promote products derived from this software without
specific prior written permission.
THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

===============================================================================

The PVRTC compression and decompression code is ported from Jeffrey Lim's
PvrTcCompressor:

https://bitbucket.org/jthlim/pvrtccompressor

Copyright © 2014, Jeffrey Lim. All Rights Reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice,
   this list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. The name of the author may not be used to endorse or promote products
   derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE AUTHOR
BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.

===============================================================================

The pvr container format decoder is derived from the QuickPVR project:
QuickPVR is Copyright (C) 2010 Limbic Software, Inc.
http://www.limbicsoftware.com/quickpvr.html

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:
* Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.
* Redistributions in binary form must reproduce the above copyright
notice, this list of conditions and the following disclaimer in the
documentation and/or other materials provided with the distribution.
* Neither the name of the Limbic Software, Inc. nor the
names of its contributors may be used to endorse or promote products
derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY LIMBIC SOFTWARE, INC. ''AS IS'' AND ANY
EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL LIMBIC SOFTWARE, INC. BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
  
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['just_audio 0.10.6 / LICENSE'],
      r'''MIT License

Copyright (c) 2019-2020 Ryan Heise and the project contributors.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

==============================================================================

This software includes the ExoPlayer library which is licensed under the Apache
License, Version 2.0.


                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS

   APPENDIX: How to apply the Apache License to your work.

      To apply the Apache License to your work, attach the following
      boilerplate notice, with the fields enclosed by brackets "[]"
      replaced with your own identifying information. (Don't include
      the brackets!)  The text should be enclosed in the appropriate
      comment syntax for the file format. We also recommend that a
      file or class name and description of purpose be included on the
      same "printed page" as the copyright notice for easier
      identification within third-party archives.

   Copyright [yyyy] [name of copyright owner]

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['mime 2.1.0 / third_party/httpd/LICENSE'],
      r'''                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS

   APPENDIX: How to apply the Apache License to your work.

      To apply the Apache License to your work, attach the following
      boilerplate notice, with the fields enclosed by brackets "[]"
      replaced with your own identifying information. (Don't include
      the brackets!)  The text should be enclosed in the appropriate
      comment syntax for the file format. We also recommend that a
      file or class name and description of purpose be included on the
      same "printed page" as the copyright notice for easier
      identification within third-party archives.

   Copyright [yyyy] [name of copyright owner]

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.



APACHE HTTP SERVER SUBCOMPONENTS: 

The Apache HTTP Server includes a number of subcomponents with
separate copyright notices and license terms. Your use of the source
code for the these subcomponents is subject to the terms and
conditions of the following licenses. 

For the mod_mime_magic component:

/*
 * mod_mime_magic: MIME type lookup via file magic numbers
 * Copyright (c) 1996-1997 Cisco Systems, Inc.
 *
 * This software was submitted by Cisco Systems to the Apache Group in July
 * 1997.  Future revisions and derivatives of this source code must
 * acknowledge Cisco Systems as the original contributor of this module.
 * All other licensing and usage conditions are those of the Apache Group.
 *
 * Some of this code is derived from the free version of the file command
 * originally posted to comp.sources.unix.  Copyright info for that program
 * is included below as required.
 * ---------------------------------------------------------------------------
 * - Copyright (c) Ian F. Darwin, 1987. Written by Ian F. Darwin.
 *
 * This software is not subject to any license of the American Telephone and
 * Telegraph Company or of the Regents of the University of California.
 *
 * Permission is granted to anyone to use this software for any purpose on any
 * computer system, and to alter it and redistribute it freely, subject to
 * the following restrictions:
 *
 * 1. The author is not responsible for the consequences of use of this
 * software, no matter how awful, even if they arise from flaws in it.
 *
 * 2. The origin of this software must not be misrepresented, either by
 * explicit claim or by omission.  Since few users ever read sources, credits
 * must appear in the documentation.
 *
 * 3. Altered versions must be plainly marked as such, and must not be
 * misrepresented as being the original software.  Since few users ever read
 * sources, credits must appear in the documentation.
 *
 * 4. This notice may not be removed or altered.
 * -------------------------------------------------------------------------
 *
 */


For the  modules\mappers\mod_imagemap.c component:

  "macmartinized" polygon code copyright 1992 by Eric Haines, erich@eye.com

For the  server\util_md5.c component:

/************************************************************************
 * NCSA HTTPd Server
 * Software Development Group
 * National Center for Supercomputing Applications
 * University of Illinois at Urbana-Champaign
 * 605 E. Springfield, Champaign, IL 61820
 * httpd@ncsa.uiuc.edu
 *
 * Copyright  (C)  1995, Board of Trustees of the University of Illinois
 *
 ************************************************************************
 *
 * md5.c: NCSA HTTPd code which uses the md5c.c RSA Code
 *
 *  Original Code Copyright (C) 1994, Jeff Hostetler, Spyglass, Inc.
 *  Portions of Content-MD5 code Copyright (C) 1993, 1994 by Carnegie Mellon
 *     University (see Copyright below).
 *  Portions of Content-MD5 code Copyright (C) 1991 Bell Communications 
 *     Research, Inc. (Bellcore) (see Copyright below).
 *  Portions extracted from mpack, John G. Myers - jgm+@cmu.edu
 *  Content-MD5 Code contributed by Martin Hamilton (martin@net.lut.ac.uk)
 *
 */


/* these portions extracted from mpack, John G. Myers - jgm+@cmu.edu */
/* (C) Copyright 1993,1994 by Carnegie Mellon University
 * All Rights Reserved.
 *
 * Permission to use, copy, modify, distribute, and sell this software
 * and its documentation for any purpose is hereby granted without
 * fee, provided that the above copyright notice appear in all copies
 * and that both that copyright notice and this permission notice
 * appear in supporting documentation, and that the name of Carnegie
 * Mellon University not be used in advertising or publicity
 * pertaining to distribution of the software without specific,
 * written prior permission.  Carnegie Mellon University makes no
 * representations about the suitability of this software for any
 * purpose.  It is provided "as is" without express or implied
 * warranty.
 *
 * CARNEGIE MELLON UNIVERSITY DISCLAIMS ALL WARRANTIES WITH REGARD TO
 * THIS SOFTWARE, INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY
 * AND FITNESS, IN NO EVENT SHALL CARNEGIE MELLON UNIVERSITY BE LIABLE
 * FOR ANY SPECIAL, INDIRECT OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
 * WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN
 * AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING
 * OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS
 * SOFTWARE.
 */

/*
 * Copyright (c) 1991 Bell Communications Research, Inc. (Bellcore)
 *
 * Permission to use, copy, modify, and distribute this material
 * for any purpose and without fee is hereby granted, provided
 * that the above copyright notice and this permission notice
 * appear in all copies, and that the name of Bellcore not be
 * used in advertising or publicity pertaining to this
 * material without the specific, prior written permission
 * of an authorized representative of Bellcore.  BELLCORE
 * MAKES NO REPRESENTATIONS ABOUT THE ACCURACY OR SUITABILITY
 * OF THIS MATERIAL FOR ANY PURPOSE.  IT IS PROVIDED "AS IS",
 * WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES.  
 */


For the util_pcre.c and ap_regex.h components:

           Copyright (c) 1997-2004 University of Cambridge

-----------------------------------------------------------------------------
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright notice,
      this list of conditions and the following disclaimer.

    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in the
      documentation and/or other materials provided with the distribution.

    * Neither the name of the University of Cambridge nor the names of its
      contributors may be used to endorse or promote products derived from
      this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.
-----------------------------------------------------------------------------


For the  srclib\apr\include\apr_md5.h component: 
/*
 * This is work is derived from material Copyright RSA Data Security, Inc.
 *
 * The RSA copyright statement and Licence for that original material is
 * included below. This is followed by the Apache copyright statement and
 * licence for the modifications made to that material.
 */

/* Copyright (C) 1991-2, RSA Data Security, Inc. Created 1991. All
   rights reserved.

   License to copy and use this software is granted provided that it
   is identified as the "RSA Data Security, Inc. MD5 Message-Digest
   Algorithm" in all material mentioning or referencing this software
   or this function.

   License is also granted to make and use derivative works provided
   that such works are identified as "derived from the RSA Data
   Security, Inc. MD5 Message-Digest Algorithm" in all material
   mentioning or referencing the derived work.

   RSA Data Security, Inc. makes no representations concerning either
   the merchantability of this software or the suitability of this
   software for any particular purpose. It is provided "as is"
   without express or implied warranty of any kind.

   These notices must be retained in any copies of any part of this
   documentation and/or software.
 */

For the  srclib\apr\passwd\apr_md5.c component:

/*
 * This is work is derived from material Copyright RSA Data Security, Inc.
 *
 * The RSA copyright statement and Licence for that original material is
 * included below. This is followed by the Apache copyright statement and
 * licence for the modifications made to that material.
 */

/* MD5C.C - RSA Data Security, Inc., MD5 message-digest algorithm
 */

/* Copyright (C) 1991-2, RSA Data Security, Inc. Created 1991. All
   rights reserved.

   License to copy and use this software is granted provided that it
   is identified as the "RSA Data Security, Inc. MD5 Message-Digest
   Algorithm" in all material mentioning or referencing this software
   or this function.

   License is also granted to make and use derivative works provided
   that such works are identified as "derived from the RSA Data
   Security, Inc. MD5 Message-Digest Algorithm" in all material
   mentioning or referencing the derived work.

   RSA Data Security, Inc. makes no representations concerning either
   the merchantability of this software or the suitability of this
   software for any particular purpose. It is provided "as is"
   without express or implied warranty of any kind.

   These notices must be retained in any copies of any part of this
   documentation and/or software.
 */
/*
 * The apr_md5_encode() routine uses much code obtained from the FreeBSD 3.0
 * MD5 crypt() function, which is licenced as follows:
 * ----------------------------------------------------------------------------
 * "THE BEER-WARE LICENSE" (Revision 42):
 * <phk@login.dknet.dk> wrote this file.  As long as you retain this notice you
 * can do whatever you want with this stuff. If we meet some day, and you think
 * this stuff is worth it, you can buy me a beer in return.  Poul-Henning Kamp
 * ----------------------------------------------------------------------------
 */

For the srclib\apr-util\crypto\apr_md4.c component:

 * This is derived from material copyright RSA Data Security, Inc.
 * Their notice is reproduced below in its entirety.
 *
 * Copyright (C) 1991-2, RSA Data Security, Inc. Created 1991. All
 * rights reserved.
 *
 * License to copy and use this software is granted provided that it
 * is identified as the "RSA Data Security, Inc. MD4 Message-Digest
 * Algorithm" in all material mentioning or referencing this software
 * or this function.
 *
 * License is also granted to make and use derivative works provided
 * that such works are identified as "derived from the RSA Data
 * Security, Inc. MD4 Message-Digest Algorithm" in all material
 * mentioning or referencing the derived work.
 *
 * RSA Data Security, Inc. makes no representations concerning either
 * the merchantability of this software or the suitability of this
 * software for any particular purpose. It is provided "as is"
 * without express or implied warranty of any kind.
 *
 * These notices must be retained in any copies of any part of this
 * documentation and/or software.
 */

For the srclib\apr-util\include\apr_md4.h component:

 *
 * This is derived from material copyright RSA Data Security, Inc.
 * Their notice is reproduced below in its entirety.
 *
 * Copyright (C) 1991-2, RSA Data Security, Inc. Created 1991. All
 * rights reserved.
 *
 * License to copy and use this software is granted provided that it
 * is identified as the "RSA Data Security, Inc. MD4 Message-Digest
 * Algorithm" in all material mentioning or referencing this software
 * or this function.
 *
 * License is also granted to make and use derivative works provided
 * that such works are identified as "derived from the RSA Data
 * Security, Inc. MD4 Message-Digest Algorithm" in all material
 * mentioning or referencing the derived work.
 *
 * RSA Data Security, Inc. makes no representations concerning either
 * the merchantability of this software or the suitability of this
 * software for any particular purpose. It is provided "as is"
 * without express or implied warranty of any kind.
 *
 * These notices must be retained in any copies of any part of this
 * documentation and/or software.
 */


For the srclib\apr-util\test\testmd4.c component:

 *
 * This is derived from material copyright RSA Data Security, Inc.
 * Their notice is reproduced below in its entirety.
 *
 * Copyright (C) 1990-2, RSA Data Security, Inc. Created 1990. All
 * rights reserved.
 *
 * RSA Data Security, Inc. makes no representations concerning either
 * the merchantability of this software or the suitability of this
 * software for any particular purpose. It is provided "as is"
 * without express or implied warranty of any kind.
 *
 * These notices must be retained in any copies of any part of this
 * documentation and/or software.
 */

For the test\zb.c component:

/*                          ZeusBench V1.01
			    ===============

This program is Copyright (C) Zeus Technology Limited 1996.

This program may be used and copied freely providing this copyright notice
is not removed.

This software is provided "as is" and any express or implied warranties, 
including but not limited to, the implied warranties of merchantability and
fitness for a particular purpose are disclaimed.  In no event shall 
Zeus Technology Ltd. be liable for any direct, indirect, incidental, special, 
exemplary, or consequential damaged (including, but not limited to, 
procurement of substitute good or services; loss of use, data, or profits;
or business interruption) however caused and on theory of liability.  Whether
in contract, strict liability or tort (including negligence or otherwise) 
arising in any way out of the use of this software, even if advised of the
possibility of such damage.

     Written by Adam Twiss (adam@zeus.co.uk).  March 1996

Thanks to the following people for their input:
  Mike Belshe (mbelshe@netscape.com) 
  Michael Campanella (campanella@stevms.enet.dec.com)

*/

''',
    );
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerDartSupplementalLicenses();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    LicenseRegistry.addLicense(() async* {
      yield const LicenseEntryWithLineBreaks(
        _androidApacheCoordinates,
        _androidApacheLicense,
      );
      yield const LicenseEntryWithLineBreaks(
        ['AndroidX DataStore / protobuf-javalite 4.28.2'],
        _dataStoreProtobufLicense,
      );
    });
  }
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['dawn'],
      r'''Files: *

// Copyright 2017-2026 The Dawn & Tint Authors
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// 1. Redistributions of source code must retain the above copyright notice, this
//    list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// 3. Neither the name of the copyright holder nor the names of its
//    contributors may be used to endorse or promote products derived from
//    this software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
// FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
// DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
// SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
// CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
// OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
// OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

------------------

Files: generator/templates/art/*
Files: tools/android/webgpu/*

                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['libjxl'],
      r'''Copyright (c) the JPEG XL Project Authors.
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['dawn / libjxl に関する注記'],
      r'''このアプリのライセンス一覧には、Flutter エンジンのライセンス収集の仕組みにより、dawn および libjxl の項目が、著作権表示とポインタ文のみの形で含まれています。これらの項目の著作権表示は、各プロジェクトの原本の表示とは異なっています。そのため、開発者は dawn および libjxl のライセンス原本の全文を、この一覧に別途追加登録しています。なお、開発者の確認したビルド構成では、dawn および libjxl のコード自体は、このアプリの Android 向けエンジンには含まれていません。''',
    );
  });
  final handler = await AudioService.init(
    builder: MusicAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationIcon: 'drawable/ic_stat_tonexa',
      androidNotificationChannelId:
          'com.example.my_music_player.channel.audio',
      androidNotificationChannelName: '音楽再生',
      androidNotificationChannelDescription: 'バックグラウンド音楽再生',
      androidNotificationOngoing: false,
      // Keep the service foreground while paused so background resume needs no restart.
      androidStopForegroundOnPause:
          MusicAudioHandler.androidStopForegroundOnPause,
    ),
  );
  _audioHandler = handler;
  runApp(const MyMusicPlayerApp());
}

class MyMusicPlayerApp extends StatelessWidget {
  const MyMusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tonexa',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja', 'JP'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('ja', 'JP')],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101014),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurpleAccent,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MusicPlayerPage(),
    );
  }
}

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key});

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  AudioPlayer get _player => _audioHandler.player;
  late final ServiceDiagnosticLogger _diagnosticLogger =
      ServiceDiagnosticLogger(_audioHandler);
  final List<StreamSubscription<dynamic>> _handlerSubscriptions = [];

  List<SongModel> _songs = [];
  List<AlbumModel> _albums = [];
  List<ArtistModel> _artists = [];

  List<SongModel> _queue = [];
  int _queueIndex = 0;
  SongModel? _currentSong;

  ArtistModel? _selectedArtist;
  AlbumModel? _selectedAlbum;

  String _page = 'albums';
  int _bottomNavIndex = 0;
  bool _loadingLibrary = true;
  bool _loadingTrack = false;
  bool _showNowPlaying = false;
  bool _showLyrics = false;
  bool _artworkBackground = true;
  static const _backgroundKey = 'artwork_background_enabled';

  Future<void> _loadBackgroundPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _artworkBackground = prefs.getBool(_backgroundKey) ?? true);
    } catch (_) {}
  }

  Future<void> _showBackgroundSettings() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayerSettingsPage(
      artworkBackground: _artworkBackground,
      songs: List<SongModel>.of(_songs),
      onPlay: _playFromLyricsManagement,
      onBackgroundChanged: (enabled) async {
        if (!mounted) return;
        setState(() => _artworkBackground = enabled);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_backgroundKey, enabled);
      },
    )));
    if (mounted) setState(() => _lyricsRevision++);
  }
  bool _shuffleEnabled = false;
  AudioServiceRepeatMode _repeatMode = AudioServiceRepeatMode.all;

  Future<void> _cycleRepeat() async {
    final next = _repeatMode == AudioServiceRepeatMode.all ? AudioServiceRepeatMode.one : _repeatMode == AudioServiceRepeatMode.one ? AudioServiceRepeatMode.none : AudioServiceRepeatMode.all;
    try { await _audioHandler.setRepeatMode(next); } catch (_) { if (mounted) _showMessage('リピートを変更できませんでした。'); }
  }

  Future<void> _playFromLyricsManagement(SongModel song) async {
    if (_loadingTrack) return;
    if (_audioHandler.mediaItem.value?.id == song.id.toString()) {
      await _audioHandler.play();
    } else {
      final existing = List<SongModel>.of(_queue);
      final index = existing.indexWhere((item) => item.id == song.id);
      if (index >= 0) {
        await _playQueueIndex(index);
        if (_audioHandler.mediaItem.value?.id == song.id.toString()) {
          await _audioHandler.play();
        }
      } else {
        await _playSong(song, [song], showNowPlaying: false);
      }
    }
    if (mounted && _error == null &&
        _audioHandler.mediaItem.value?.id == song.id.toString()) {
      await _openFullLyrics();
    }
  }

  Future<void> _searchLyrics(SongModel song) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Google で歌詞を検索'),
        content: const Text('曲名とアーティスト名を Google に送信し、ブラウザで検索します。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('検索'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final uri = Uri.https('www.google.com', '/search', {
      'q': '${song.title} ${song.artist ?? ''} 歌詞',
    });
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
        _showMessage('ブラウザを開けませんでした');
      }
    } catch (_) {
      if (mounted) _showMessage('ブラウザを開けませんでした');
    }
  }

  int _lyricsRevision = 0;

  Future<void> _openFullLyrics() async {
    var reloadToken = 0;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => StreamBuilder<MediaItem?>(
      stream: _audioHandler.mediaItem,
      initialData: _audioHandler.mediaItem.value,
      builder: (context, snapshot) {
        final item = snapshot.data;
        final song = item == null ? null : _songForId(item.id);
        return StatefulBuilder(builder: (context, refresh) => Scaffold(
          backgroundColor: const Color(0xFF101014),
          appBar: AppBar(title: Text(song?.title ?? '歌詞', maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
            if (song != null) PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'edit') {
                  final changed = await openLyricsEditor(context, path: song.data, title: song.title);
                  if (changed == true && context.mounted) { refresh(() => reloadToken++); if (mounted) setState(() => _lyricsRevision++); }
                } else if (value == 'offset') {
                  final changed = await LyricsPreferences.adjust(context, song.data);
                  if (changed && context.mounted) { refresh(() => reloadToken++); if (mounted) setState(() => _lyricsRevision++); }
                } else if (value == 'in_app_search') {
                  final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LyricsSearchPage(path: song.data, title: song.title, artist: song.artist ?? '', album: song.album ?? '')));
                  if (changed == true && context.mounted) { refresh(() => reloadToken++); if (mounted) setState(() => _lyricsRevision++); }
                } else if (value == 'search') { await _searchLyrics(song); } else { refresh(() => reloadToken++); }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('歌詞編集')), PopupMenuItem(value: 'offset', child: Text('同期タイミング調整')), PopupMenuItem(value: 'in_app_search', child: Text('アプリ内歌詞検索（テスト）')), PopupMenuItem(value: 'search', child: Text('歌詞を検索（ブラウザ）')), PopupMenuItem(value: 'refresh', child: Text('端末内の歌詞を再確認'))],
            ),
          ]),
          body: DownSwipeBack(lyricsMode: true, onBack: () => Navigator.of(context).maybePop(), onHorizontal: (next) { if (!_loadingTrack) { if (next) { _nextTrack(); } else { _previousTrack(); } } }, child: song == null ? const Center(child: Text('曲を選択してください')) : Stack(fit: StackFit.expand, children: [
            if (_artworkBackground) IgnorePointer(child: PlayerArtworkBackground(request: ArtworkRequest(id: song.albumId ?? song.id, type: song.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM, size: 500, quality: 100), generation: artworkImageCache.generation)),
            SafeArea(child: Column(children: [
              ListTile(leading: SizedBox(width: 48, height: 48, child: CachedArtworkWidget(id: song.albumId ?? song.id, type: song.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM, nullArtworkWidget: _coverPlaceholder())), title: Text(song.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(song.album ?? '', maxLines: 1, overflow: TextOverflow.ellipsis)),
              Expanded(child: LyricsPanel(key: ValueKey(song.data), path: song.data, reloadToken: reloadToken, onSearch: () async {
                final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => LyricsSearchPage(path: song.data, title: song.title, artist: song.artist ?? '', album: song.album ?? '')));
                if (changed == true && context.mounted) { refresh(() => reloadToken++); if (mounted) setState(() => _lyricsRevision++); }
              }, positions: _player.positionStream, currentPosition: () => _player.position, fullScreen: true, onClose: () {}, onDiagnostic: (fields) => _logDiagnostic('LYRICS_RESULT', fields: {...fields, 'songId': song.id}))),
              ClipRRect(borderRadius: BorderRadius.circular(18), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: ColoredBox(color: const Color(0x99302939), child: Column(mainAxisSize: MainAxisSize.min, children: [_buildMiniPlayer(), _buildMiniProgress()])))),
            ])),
          ])),
        ));
      },
    )));
  }
  bool _sleepTimerActive = false;
  final AudioInfoAnalyzer _audioInfoAnalyzer = AudioInfoAnalyzer();
  int _previousBottomNavIndex = 0;
  late final AnimationController _playerDrag = AnimationController.unbounded(vsync: this);
  Offset _playerSwipeDelta = Offset.zero;
  Axis? _playerSwipeAxis;
  bool _playerSwipeAllowed = false;
  bool _playerSwipeSettling = false;

  Widget _playerSwipeRegion(Widget child) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    dragStartBehavior: DragStartBehavior.down,
    onPanStart: (details) {
      final x = details.globalPosition.dx;
      _playerSwipeAllowed = !_playerSwipeSettling &&
          x >= 40 && x <= MediaQuery.sizeOf(context).width - 40;
      _playerSwipeDelta = Offset.zero;
      _playerSwipeAxis = null;
    },
    onPanUpdate: (details) {
      if (!_playerSwipeAllowed) return;
      _playerSwipeDelta += details.delta;
      final dx = _playerSwipeDelta.dx.abs();
      final dy = _playerSwipeDelta.dy.abs();
      if (_playerSwipeAxis == null && max(dx, dy) >= 16) {
        if (dx > dy * 1.25) {
          _playerSwipeAxis = Axis.horizontal;
        } else if (dy > dx * 1.25) {
          _playerSwipeAxis = Axis.vertical;
        }
      }
      if (_playerSwipeAxis == Axis.vertical) {
        _playerDrag.value = max(0.0, _playerSwipeDelta.dy);
      }
    },
    onPanEnd: (details) {
      if (!_playerSwipeAllowed) return;
      _playerSwipeAllowed = false;
      final velocity = details.velocity.pixelsPerSecond;
      if (_playerSwipeAxis == Axis.horizontal && !_loadingTrack) {
        final dx = _playerSwipeDelta.dx;
        if (dx.abs() >= 70 || (dx.abs() >= 24 && velocity.dx.abs() >= 450 && dx * velocity.dx > 0)) {
          if (dx < 0) {
            _nextTrack();
          } else {
            _previousTrack();
          }
        }
      } else if (_playerSwipeAxis == Axis.vertical) {
        final close = _playerDrag.value >= 100 ||
            (_playerDrag.value >= 30 && velocity.dy >= 600);
        unawaited(_settlePlayerSwipe(close));
      }
    },
    onPanCancel: () {
      _playerSwipeAllowed = false;
      if (!_playerSwipeSettling && _playerDrag.value > 0) {
        unawaited(_settlePlayerSwipe(false));
      }
    },
    child: child,
  );

  Future<void> _settlePlayerSwipe(bool close) async {
    if (_playerSwipeSettling) return;
    _playerSwipeSettling = true;
    try {
      await _playerDrag.animateTo(
        close ? MediaQuery.sizeOf(context).height : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      ).orCancel;
      if (mounted && close && _showNowPlaying) _goBack();
    } on TickerCanceled {
      // The screen was disposed or another navigation action reset the drag.
    } finally {
      if (mounted) {
        _playerDrag.value = 0;
        _playerSwipeSettling = false;
      }
    }
  }
  AudioInfoStatus _audioInfoStatus = AudioInfoStatus.unselected;
  String _currentAudioInfo = '音源未選択';
  final Map<String, DateTime> _lastPlaybackPointerUpAt = {};
  final Map<String, PointerDeviceKind> _lastPlaybackPointerKind = {};
  String? _error;

  // プレイリスト名と曲IDを端末内に保存する
  final Map<String, List<int>> _playlists = {};
  static const String _playlistsStorageKey = 'my_music_player_playlists_v1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _logDiagnostic('APP_STARTED');
    unawaited(_loadBackgroundPreference());

    _handlerSubscriptions.add(
      _audioHandler.playbackState.listen((state) {
        if (!mounted) return;
        final queueIndex = state.queueIndex ?? _queueIndex;
        final nextError = state.processingState == AudioProcessingState.error
            ? state.errorMessage ?? '再生エラー'
            : _error;
        if (queueIndex == _queueIndex && nextError == _error && state.repeatMode == _repeatMode) return;
        setState(() {
          _queueIndex = queueIndex;
          _repeatMode = state.repeatMode;
          if (state.processingState == AudioProcessingState.error) {
            _error = nextError;
          }
        });
      }),
    );
    _handlerSubscriptions.add(
      _audioHandler.queue.listen((items) {
        if (!mounted) return;
        final songs = items
            .map((item) => _songForId(item.id))
            .whereType<SongModel>()
            .toList();
        setState(() {
          _queue = songs;
          final index = _audioHandler.playbackState.value.queueIndex;
          if (index != null && index < _queue.length) _queueIndex = index;
        });
      }),
    );
    _handlerSubscriptions.add(
      _audioHandler.mediaItem.listen((item) {
        if (!mounted || item == null) return;
        final song = _songForId(item.id);
        if (song == null) return;
        final changed =
            _currentSong?.id != song.id || _currentSong?.data != song.data;
        setState(() {
          _currentSong = song;
          _queueIndex = _audioHandler.playbackState.value.queueIndex ?? _queueIndex;
          if (changed || _audioInfoStatus == AudioInfoStatus.unselected) {
            _audioInfoStatus = AudioInfoStatus.loading;
            _currentAudioInfo = '音源情報を確認中…';
          }
        });
        _requestAudioInfo(
          song,
          source: changed ? 'mediaItemChanged' : 'mediaItemRepeated',
        );
      }),
    );
    _handlerSubscriptions.add(
      _audioHandler.customState.listen((state) {
        if (!mounted || state is! Map) return;
        final loadingTrack = state['loadingTrack'] == true;
        final sleepTimerActive = state['sleepTimerActive'] == true;
        final shuffleEnabled = state['shuffleEnabled'] == true;
        if (loadingTrack == _loadingTrack &&
            sleepTimerActive == _sleepTimerActive &&
            shuffleEnabled == _shuffleEnabled) {
          return;
        }
        setState(() {
          _loadingTrack = loadingTrack;
          _sleepTimerActive = sleepTimerActive;
          _shuffleEnabled = shuffleEnabled;
        });
      }),
    );
    _loadLibrary();
  }

  SongModel? _songForId(String id) {
    final songId = int.tryParse(id);
    if (songId == null) return null;
    for (final song in _songs) {
      if (song.id == songId) return song;
    }
    for (final song in _queue) {
      if (song.id == songId) return song;
    }
    return null;
  }

  void _recordPlayerSnapshot(
    String event, {
    Map<String, Object?> extraFields = const {},
  }) {
    _sendDiagnosticAction(
      'recordPlayerSnapshot',
      {'event': event, 'fields': Map<String, dynamic>.from(extraFields)},
    );
  }

  void _logDiagnostic(String event, {Map<String, Object?> fields = const {}}) {
    _sendDiagnosticAction(
      'diagnosticLog',
      {'event': event, 'fields': Map<String, dynamic>.from(fields)},
    );
  }

  void _sendDiagnosticAction(String name, Map<String, dynamic> extras) {
    unawaited(
      _audioHandler.customAction(name, extras).catchError(
        (Object error, StackTrace stackTrace) {
          debugPrint('Diagnostic action failed');
        },
      ),
    );
  }

  void _recordPlaybackButtonPointerEvent(
    String source,
    String phase,
    PointerEvent event,
  ) {
    if (phase == 'down' || phase == 'cancel') {
      _lastPlaybackPointerUpAt.remove(source);
      _lastPlaybackPointerKind.remove(source);
    }
    if (phase == 'up') {
      _lastPlaybackPointerUpAt[source] = DateTime.now();
      _lastPlaybackPointerKind[source] = event.kind;
    }

    _diagnosticLogger.log(
      'PLAYBACK_BUTTON_POINTER_${phase.toUpperCase()}',
      fields: {
        'source': source,
        'pointerKind': event.kind.name,
        'pointerTimestampMs': event.timeStamp.inMilliseconds,
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_audioHandler.saveResume());
    _diagnosticLogger.log(
      'APP_LIFECYCLE',
      fields: {
        'state': state.name,
        'playing': _player.playing,
        'processingState': _player.processingState.name,
        'positionMs': _player.position.inMilliseconds,
      },
    );
  }

  final _localLibrary = const LocalMusicLibrary();
  late final _localSource = LocalMusicSource(_audioQuery, library: _localLibrary);

  Future<void> _loadLibrary() async {
    _audioInfoAnalyzer.invalidate();
    if (mounted) {
      setState(() {
        _loadingLibrary = true;
        _error = null;
      });
    }

    try {
      final library = await _localSource.loadLibrarySnapshot();
      final songs = library.songs;
      final albums = library.albums;
      final artists = library.artists;

      if (!mounted) return;

      artworkImageCache.invalidateAll();
      setState(() {
        _songs = songs;
        _albums = albums;
        _artists = artists;
        _loadingLibrary = false;
        _queue = _audioHandler.queue.value
            .map((item) => _songForId(item.id))
            .whereType<SongModel>()
            .toList();
        _currentSong = _songForId(_audioHandler.mediaItem.value?.id ?? '');
        _queueIndex =
            _audioHandler.playbackState.value.queueIndex ?? _queueIndex;
        _audioInfoStatus = _currentSong == null
            ? AudioInfoStatus.unselected
            : AudioInfoStatus.loading;
        _currentAudioInfo = _currentSong == null
            ? '音源未選択'
            : '音源情報を確認中…';
      });
      final currentSong = _currentSong;
      if (currentSong != null) {
        _requestAudioInfo(currentSong, source: 'libraryReload');
      }
      await _audioHandler.restoreResume(songs.map((item) => <String, dynamic>{
        'id': item.id.toString(), 'title': item.title, 'artist': item.artist,
        'album': item.album, 'durationMs': item.duration, 'path': item.data,
      }).toList());
      if (mounted) setState(() {
        _currentSong = _songForId(_audioHandler.mediaItem.value?.id ?? '');
        _queue = _audioHandler.queue.value.map((item) => _songForId(item.id)).whereType<SongModel>().toList();
        _queueIndex = _audioHandler.playbackState.value.queueIndex ?? 0;
      });
      await _loadPlaylists();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingLibrary = false;
        _error = '音楽ライブラリを読み込めませんでした。\n$e';
      });
      final currentSong = _currentSong;
      if (currentSong != null) {
        _requestAudioInfo(currentSong, source: 'libraryReloadFailed');
      }
    }
  }

  List<SongModel> _songsForAlbum(AlbumModel album) =>
      _localLibrary.songsForAlbum(_songs, album);

  List<AlbumModel> _albumsForArtist(ArtistModel artist) =>
      _localLibrary.albumsForArtist(_albums, artist);

  void _requestAudioInfo(SongModel song, {required String source}) {
    final requestId = _audioInfoAnalyzer.beginRequest();
    _diagnosticLogger.log(
      'AUDIO_INFO_REQUESTED',
      fields: {
        'songId': song.id,
        'requestId': requestId,
        'source': source,
        'extension': song.fileExtension.toLowerCase(),
      },
    );
    unawaited(_resolveAudioInfo(song, requestId));
  }

  bool _isCurrentAudioInfoRequest(SongModel song, int requestId) {
    return mounted &&
        _audioInfoAnalyzer.isCurrentRequest(requestId) &&
        _currentSong?.id == song.id &&
        _currentSong?.data == song.data;
  }

  Future<void> _resolveAudioInfo(SongModel song, int requestId) async {
    final stopwatch = Stopwatch()..start();
    AudioInfoRequest? request;
    try {
      request = await _audioInfoAnalyzer.request(
        songId: song.id,
        path: song.data,
        extension: song.fileExtension,
      );
      if (request.disposition == AudioInfoRequestDisposition.started) {
        _diagnosticLogger.log(
          'AUDIO_INFO_ANALYSIS_STARTED',
          fields: {
            'songId': song.id,
            'requestId': requestId,
            'generation': _audioInfoAnalyzer.generation,
          },
        );
      } else {
        _diagnosticLogger.log(
          'AUDIO_INFO_DUPLICATE_SUPPRESSED',
          fields: {
            'songId': song.id,
            'requestId': requestId,
            'disposition': request.disposition.name,
          },
        );
      }

      final result = await request.result;
      stopwatch.stop();
      if (!_isCurrentAudioInfoRequest(song, requestId)) {
        _diagnosticLogger.log(
          'AUDIO_INFO_STALE_RESULT_DISCARDED',
          fields: {
            'songId': song.id,
            'requestId': requestId,
            'elapsedMs': stopwatch.elapsedMilliseconds,
          },
        );
        return;
      }

      _logAudioInfoResult(song.id, requestId, result, stopwatch);
      setState(() {
        _audioInfoStatus = result.status;
        _currentAudioInfo = result.displayText;
      });
    } catch (error) {
      stopwatch.stop();
      _diagnosticLogger.log(
        'AUDIO_INFO_ANALYSIS_FAILED',
        fields: {
          'songId': song.id,
          'requestId': requestId,
          'errorType': error.runtimeType.toString(),
          'elapsedMs': stopwatch.elapsedMilliseconds,
          'timedOut': error is TimeoutException,
          'sourceChanged': error is AudioInfoSourceChangedException,
        },
      );
      if (!_isCurrentAudioInfoRequest(song, requestId)) {
        _diagnosticLogger.log(
          'AUDIO_INFO_STALE_RESULT_DISCARDED',
          fields: {'songId': song.id, 'requestId': requestId},
        );
        return;
      }
      setState(() {
        _audioInfoStatus = AudioInfoStatus.failure;
        _currentAudioInfo = AudioInfoResult(
          status: AudioInfoStatus.failure,
          extension: song.fileExtension,
        ).displayText;
      });
    }
  }

  void _logAudioInfoResult(
    int songId,
    int requestId,
    AudioInfoResult result,
    Stopwatch stopwatch,
  ) {
    final fields = <String, Object?>{
      'songId': songId,
      'requestId': requestId,
      'elapsedMs': stopwatch.elapsedMilliseconds,
    };
    switch (result.status) {
      case AudioInfoStatus.success:
        _diagnosticLogger.log(
          'AUDIO_INFO_ANALYSIS_SUCCEEDED',
          fields: {
            ...fields,
            'codec': result.codec,
            'container': result.container,
            'sampleRate': result.sampleRate,
            'decoderOutputSampleRate': result.decoderOutputSampleRate,
            'bitsPerSample': result.bitsPerSample,
            'storedBitsPerSample': result.storedBitsPerSample,
            'channels': result.channels,
            'bitrateKbps': result.bitrateKbps,
            'bitrateKind': result.bitrateKind?.name,
            'bitrateEstimated':
                result.bitrateKind == AudioInfoBitrateKind.fileEstimate ||
                result.bitrateKind == AudioInfoBitrateKind.sampledAverage,
          },
        );
        break;
      case AudioInfoStatus.unsupported:
        _diagnosticLogger.log(
          'AUDIO_INFO_FORMAT_UNSUPPORTED',
          fields: {...fields, 'extension': result.extension},
        );
        break;
      case AudioInfoStatus.failure:
        _diagnosticLogger.log('AUDIO_INFO_ANALYSIS_FAILED', fields: fields);
        break;
      case AudioInfoStatus.unselected:
      case AudioInfoStatus.loading:
        break;
    }
  }

  Future<void> _playSong(
    SongModel song,
    List<SongModel> queue, {
    bool? showNowPlaying,
  }) async {
    if (queue.isEmpty || _loadingTrack) {
      _diagnosticLogger.log(
        'PLAY_SONG_REJECTED',
        fields: {
          'reason': queue.isEmpty ? 'emptyQueue' : 'trackLoading',
          'songId': song.id,
          'loadingTrack': _loadingTrack,
        },
      );
      return;
    }

    final index = queue.indexWhere((item) => item.id == song.id);
    if (index < 0) {
      _diagnosticLogger.log(
        'PLAY_SONG_REJECTED',
        fields: {'reason': 'songNotInQueue', 'songId': song.id},
      );
      return;
    }

    _diagnosticLogger.log(
      'PLAY_SONG_START',
      fields: {
        'songId': song.id,
        'fileExtension': song.fileExtension,
        'queueIndex': index,
        'queueLength': queue.length,
      },
    );

    setState(() {
      _queue = List<SongModel>.from(queue);
      _queueIndex = index;
      _currentSong = song;
      _audioInfoStatus = AudioInfoStatus.loading;
      _currentAudioInfo = '音源情報を確認中…';
      _loadingTrack = true;
      _showNowPlaying = showNowPlaying ?? true;
      _error = null;
    });
    _requestAudioInfo(song, source: 'manualSelection');

    try {
      await _audioHandler.customAction('selectQueueAndPlay', {
        'source': 'librarySelection',
        'selectedId': song.id.toString(),
        'queue': queue
            .map(
              (item) => <String, dynamic>{
                'id': item.id.toString(),
                'title': item.title,
                'artist': item.artist,
                'album': item.album,
                'durationMs': item.duration,
                'path': item.data,
              },
            )
            .toList(),
      });
    } catch (e) {
      _diagnosticLogger.log(
        'PLAY_SONG_ERROR',
        fields: {
          'songId': song.id,
          'errorType': e.runtimeType.toString(),
          'message': '$e',
        },
      );
      if (mounted) setState(() => _error = 'この曲を再生できませんでした。\n$e');
    } finally {
      if (mounted) {
        setState(() {
          _loadingTrack = false;
        });
      }
    }
  }

  Future<void> _playQueueIndex(int index) async {
    if (_queue.isEmpty || _loadingTrack) {
      _diagnosticLogger.log(
        'QUEUE_INDEX_REJECTED',
        fields: {
          'requestedIndex': index,
          'queueLength': _queue.length,
          'loadingTrack': _loadingTrack,
        },
      );
      return;
    }

    final safeIndex = (index + _queue.length) % _queue.length;
    _diagnosticLogger.log(
      'QUEUE_INDEX_SELECTED',
      fields: {
        'requestedIndex': index,
        'selectedIndex': safeIndex,
        'songId': _queue[safeIndex].id,
        'queueLength': _queue.length,
      },
    );
    try {
      await _audioHandler.customAction('skipToIndex', {
        'index': safeIndex,
        'source': 'appQueue',
      });
    } catch (error) {
      _diagnosticLogger.log(
        'QUEUE_INDEX_ERROR',
        fields: {'errorType': error.runtimeType.toString(), 'message': '$error'},
      );
      _showMessage('曲を切り替えられませんでした: $error');
    }
  }

  Future<void> _nextTrack() async {
    _diagnosticLogger.log(
      'NEXT_TRACK_REQUEST',
      fields: {'queueIndex': _queueIndex, 'queueLength': _queue.length},
    );
    if (_queue.isEmpty) return;
    await _playQueueIndex(_queueIndex + 1);
  }

  Future<void> _previousTrack() async {
    _diagnosticLogger.log(
      'PREVIOUS_TRACK_REQUEST',
      fields: {'queueIndex': _queueIndex, 'queueLength': _queue.length},
    );
    if (_queue.isEmpty) return;
    await _playQueueIndex(_queueIndex - 1);
  }

  Future<void> _togglePlayback({required String source}) async {
    final callbackAt = DateTime.now();
    final pointerUpAt = _lastPlaybackPointerUpAt[source];
    final pointerAge = pointerUpAt == null
        ? null
        : callbackAt.difference(pointerUpAt);
    final pointerTriggered = pointerAge != null &&
        !pointerAge.isNegative &&
        pointerAge <= const Duration(seconds: 2);
    final triggerClass = pointerTriggered
        ? 'pointer'
        : 'nonPointerOrUnknown';
    final pointerKind = pointerTriggered
        ? _lastPlaybackPointerKind[source]?.name
        : null;

    if (pointerTriggered) {
      _lastPlaybackPointerUpAt.remove(source);
      _lastPlaybackPointerKind.remove(source);
    }

    if (_loadingTrack) return;

    if (_currentSong == null) {
      if (_songs.isNotEmpty) {
        await _playSong(_songs.first, _songs);
      } else {
        _showMessage('再生できる曲がありません。');
      }
      return;
    }

    try {
      await _audioHandler.customAction('togglePlayback', {
        'source': source,
        'callbackAt': callbackAt.toIso8601String(),
        'triggerClass': triggerClass,
        'accessibilityPossible': !pointerTriggered,
        'pointerKind': pointerKind,
        'pointerUpAgeMs': pointerAge?.inMilliseconds,
      });
    } catch (e) {
      _diagnosticLogger.log(
        'PLAYBACK_CONTROL_ERROR',
        fields: {'errorType': e.runtimeType.toString(), 'message': '$e'},
      );
      _showMessage('再生できませんでした: $e');
    }
  }

  void _toggleShuffle() {
    if (_queue.length < 2) {
      _showMessage('シャッフルするには2曲以上必要です。');
      return;
    }

    unawaited(_toggleShuffleInHandler());
  }

  Future<void> _toggleShuffleInHandler() async {
    try {
      final enabled = await _audioHandler.customAction('toggleShuffle', {
        'source': 'nowPlaying',
      }) as bool;
      if (mounted) {
        _showMessage(
          enabled ? 'シャッフルをオンにしました。' : 'シャッフルをオフにしました。',
        );
      }
    } catch (error) {
      _diagnosticLogger.log(
        'SHUFFLE_CONTROL_ERROR',
        fields: {'errorType': error.runtimeType.toString()},
      );
      _showMessage('シャッフルを変更できませんでした。');
    }
  }

  Future<void> _showSleepTimerDialog() async {
    final selectedMinutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('スリープタイマー'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('設定した時間が経つと再生を停止します。'),
            const SizedBox(height: 12),
            for (final minutes in [15, 30, 45, 60, 90])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('$minutes分後に停止'),
                onTap: () => Navigator.of(dialogContext).pop(minutes),
              ),
            if (_sleepTimerActive)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_off),
                title: const Text('タイマーを解除'),
                onTap: () => Navigator.of(dialogContext).pop(0),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('キャンセル'),
          ),
        ],
      ),
    );

    if (selectedMinutes == null || !mounted) return;

    try {
      await _audioHandler.customAction(
        selectedMinutes == 0 ? 'clearSleepTimer' : 'setSleepTimer',
        selectedMinutes == 0 ? null : {'minutes': selectedMinutes},
      );
      if (!mounted) return;
      setState(() => _sleepTimerActive = selectedMinutes > 0);
      _showMessage(
        selectedMinutes == 0
            ? 'スリープタイマーを解除しました。'
            : '$selectedMinutes分後に再生を停止します。',
      );
    } catch (error) {
      _diagnosticLogger.log(
        'SLEEP_TIMER_CONTROL_ERROR',
        fields: {'errorType': error.runtimeType.toString()},
      );
      _showMessage('スリープタイマーを設定できませんでした。');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _shareDiagnosticLogs() async {
    try {
      _diagnosticLogger.log('DIAGNOSTIC_LOG_SHARE_REQUESTED');
      final files = await _diagnosticLogger.getLogFiles();
      if (files.isEmpty) {
        _showMessage('共有できる診断ログがありません。');
        return;
      }

      await SharePlus.instance.share(
        ShareParams(
          files: files
              .map((file) => XFile(file.path, mimeType: 'text/plain'))
              .toList(),
        ),
      );
    } catch (error) {
      _diagnosticLogger.log(
        'DIAGNOSTIC_LOG_SHARE_FAILED',
        fields: {
          'errorType': error.runtimeType.toString(),
          'message': '$error',
        },
      );
      _showMessage('診断ログを共有できませんでした: $error');
    }
  }

  Future<void> _clearDiagnosticLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('診断ログを削除'),
        content: const Text('端末に保存されている診断ログを削除しますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('キャンセル')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('削除')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _diagnosticLogger.clear();
      _diagnosticLogger.log('DIAGNOSTIC_LOGS_CLEARED');
      _showMessage('診断ログを削除しました。');
    } catch (error) {
      _showMessage('診断ログを削除できませんでした: $error');
    }
  }

  void _onDiagnosticMenuSelected(String action) {
    if (action == 'share') {
      unawaited(_shareDiagnosticLogs());
    } else if (action == 'clear') {
      unawaited(_clearDiagnosticLogs());
    } else if (action == 'artworkStats') {
      _diagnosticLogger.log(
        'ARTWORK_CACHE_STATS',
        fields: artworkImageCache.takeDiagnosticSnapshot(),
      );
    }
  }

  Future<void> _shareCurrentSongToX() async {
    final song = _currentSong;
    _recordPlayerSnapshot(
      'X_SHARE_STARTED',
      extraFields: {'songId': song?.id},
    );
    if (song == null) {
      _diagnosticLogger.log(
        'X_SHARE_FINISHED',
        fields: {'result': 'noCurrentSong'},
      );
      _showMessage('先に共有したい曲を再生してください。');
      return;
    }

    final artist = (song.artist?.trim().isNotEmpty ?? false)
        ? song.artist!.trim()
        : 'アーティスト不明';
    final album = (song.album?.trim().isNotEmpty ?? false)
        ? song.album!.trim()
        : 'アルバム不明';

    final postText = '''
#NowPlaying
タイトル：${song.title}
アーティスト：$artist
アルバム：$album
''';

    try {
      final artworkId = song.albumId ?? song.id;
      final artworkType =
          song.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM;

      final artworkBytes = await artworkImageCache.load(
        ArtworkRequest(
          id: artworkId,
          type: artworkType,
          format: ArtworkFormat.JPEG,
          size: 1000,
          quality: 100,
        ),
      );

      if (artworkBytes == null || artworkBytes.isEmpty) {
        if (!mounted) return;
        _showMessage('ジャケット画像が見つかりません。文章だけ共有します。');
        _diagnosticLogger.log(
          'X_SHARE_REQUESTED',
          fields: {'songId': song.id, 'payloadType': 'text'},
        );
        await SharePlus.instance.share(
          ShareParams(text: postText),
        );
        _recordPlayerSnapshot(
          'X_SHARE_RETURNED',
          extraFields: {'songId': song.id, 'payloadType': 'text'},
        );
        _diagnosticLogger.log(
          'X_SHARE_FINISHED',
          fields: {'songId': song.id, 'result': 'returned'},
        );
        return;
      }

      final artworkFile = await writeNowPlayingShareArtwork(artworkBytes);

      _diagnosticLogger.log(
        'X_SHARE_REQUESTED',
        fields: {'songId': song.id, 'payloadType': 'textAndArtwork'},
      );
      await SharePlus.instance.share(
        ShareParams(
          text: postText,
          files: [XFile(artworkFile.path, mimeType: 'image/jpeg')],
        ),
      );
      _recordPlayerSnapshot(
        'X_SHARE_RETURNED',
        extraFields: {'songId': song.id, 'payloadType': 'textAndArtwork'},
      );
      _diagnosticLogger.log(
        'X_SHARE_FINISHED',
        fields: {'songId': song.id, 'result': 'returned'},
      );
    } catch (e) {
      _recordPlayerSnapshot(
        'X_SHARE_ERROR',
        extraFields: {
          'songId': song.id,
          'errorType': e.runtimeType.toString(),
          'message': '$e',
        },
      );
      _diagnosticLogger.log(
        'X_SHARE_FINISHED',
        fields: {'songId': song.id, 'result': 'error'},
      );
      if (mounted) {
        _showMessage('共有できませんでした: $e');
      }
    }
  }

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistsStorageKey);
      if (raw == null) return;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _playlists
          ..clear()
          ..addAll(decoded.map(
            (name, ids) => MapEntry(
              name,
              (ids as List).whereType<num>().map((id) => id.toInt()).toList(),
            ),
          ));
      });
    } catch (_) {
      _showMessage('プレイリストを読み込めませんでした。');
    }
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_playlistsStorageKey, jsonEncode(_playlists));
  }

  Future<void> _createPlaylist() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プレイリストを作成'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            hintText: 'プレイリスト名',
            counterText: '',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('作成'),
          ),
        ],
      ),
    );
    // ダイアログ終了直後は TextField のフォーカス処理が残ることがあるため、
    // 1フレーム後にコントローラーを破棄する。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });

    if (name == null || name.isEmpty || !mounted) return;
    if (_playlists.containsKey(name)) {
      _showMessage('同じ名前のプレイリストがあります。');
      return;
    }

    setState(() => _playlists[name] = <int>[]);
    await _savePlaylists();
    _showMessage('「$name」を作成しました。');
  }

  Future<void> _addSongToPlaylist(SongModel song) async {
    if (_playlists.isEmpty) {
      final create = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('プレイリストがありません'),
          content: const Text('先にプレイリストを作成しますか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('作成する'),
            ),
          ],
        ),
      );
      if (create == true) await _createPlaylist();
      if (_playlists.isEmpty) return;
    }

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プレイリストに追加'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: _playlists.keys.map((name) {
              final alreadyAdded = _playlists[name]!.contains(song.id);
              return ListTile(
                leading: Icon(
                  alreadyAdded ? Icons.check_circle : Icons.queue_music,
                  color: alreadyAdded ? const Color(0xFFC3A0FF) : null,
                ),
                title: Text(name),
                subtitle: Text(alreadyAdded ? '追加済み' : 'タップして追加'),
                onTap: () => Navigator.pop(dialogContext, name),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('閉じる'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(dialogContext, '__create__'),
            icon: const Icon(Icons.add),
            label: const Text('新規作成'),
          ),
        ],
      ),
    );

    if (selected == '__create__') {
      await _createPlaylist();
      return;
    }
    if (selected == null || !mounted) return;

    final ids = _playlists[selected]!;
    if (ids.contains(song.id)) {
      _showMessage('この曲は「$selected」に追加済みです。');
      return;
    }
    setState(() => ids.add(song.id));
    await _savePlaylists();
    _showMessage('「$selected」に追加しました。');
  }

  Future<void> _renamePlaylist(String oldName) async {
    final controller = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プレイリスト名を変更'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(hintText: '新しい名前', counterText: ''),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('キャンセル')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('変更')),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (newName == null || newName.isEmpty || !mounted || newName == oldName) return;
    if (_playlists.containsKey(newName)) {
      _showMessage('同じ名前のプレイリストがあります。');
      return;
    }
    setState(() {
      _playlists[newName] = _playlists.remove(oldName) ?? <int>[];
    });
    await _savePlaylists();
    _showMessage('プレイリスト名を変更しました。');
  }

  Future<void> _deletePlaylist(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プレイリストを削除'),
        content: Text('「$name」を削除しますか？\n曲ファイル自体は削除されません。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('キャンセル')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('削除')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _playlists.remove(name));
    await _savePlaylists();
    _showMessage('「$name」を削除しました。');
  }

  Future<void> _removeSongFromPlaylist(String playlistName, SongModel song) async {
    setState(() => _playlists[playlistName]?.remove(song.id));
    await _savePlaylists();
    _showMessage('プレイリストから削除しました。');
  }

  Future<void> _addToPlaybackQueue(List<SongModel> songs, bool next) async {
    try {
      final count = await _audioHandler.customAction('addToQueue', {
        'next': next,
        'items': songs.map((item) => <String, dynamic>{
          'id': item.id.toString(),
          'title': item.title,
          'artist': item.artist,
          'album': item.album,
          'durationMs': item.duration,
          'path': item.data,
        }).toList(),
      });
      if (!mounted) return;
      _showMessage(count == 0 ? '追加できる新しい曲はありません' : '$count 曲を再生キューに追加しました');
    } catch (error) {
      if (mounted) _showMessage('再生キューに追加できませんでした');
    }
  }

  Widget _queueAddMenu(List<SongModel> Function() songs, {SongModel? playlistSong}) {
    return PopupMenuButton<String>(
      tooltip: '曲の操作',
      onSelected: (action) {
        if (action == 'playlist' && playlistSong != null) {
          _addSongToPlaylist(playlistSong);
        } else {
          _addToPlaybackQueue(songs(), action == 'next');
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'next', child: Text('次に再生')),
        const PopupMenuItem(value: 'last', child: Text('再生キューの最後に追加')),
        if (playlistSong != null)
          const PopupMenuItem(value: 'playlist', child: Text('プレイリストに追加')),
      ],
    );
  }

  bool _showSavedPlaylists = false;

  Future<void> _editQueue(List<MediaItem> items, int from, int? to) async {
    try {
      final changed = await _audioHandler.customAction('editQueue', {
        'expected': items.map((item) => item.id).toList(),
        'from': from,
        'to': to,
      });
      if (changed != true && mounted) _showMessage('再生キューが変わりました。もう一度操作してください。');
    } catch (error) {
      if (mounted) _showMessage('再生キューを編集できませんでした');
    }
  }

  Widget _buildQueueTab() => PlaybackQueuePanel(
    items: _audioHandler.queue.value,
    current: _audioHandler.playbackState.value.queueIndex ?? _queueIndex,
    showSavedPlaylists: _showSavedPlaylists,
    loadingTrack: _loadingTrack,
    playlists: _buildPlaylistsTab(),
    onShowPlaylists: (value) => setState(() => _showSavedPlaylists = value),
    onEdit: _editQueue,
    songForId: _songForId,
    coverPlaceholder: () => _coverPlaceholder(),
    onPlay: (index, item, selected) async {
      try {
        if (!selected) await _audioHandler.skipToQueueItem(index);
        if (_audioHandler.mediaItem.value?.id == item.id) {
          await _audioHandler.play();
        }
      } catch (error) {
        _showMessage('曲を再生できませんでした: $error');
      }
    },
  );

  Widget _buildPlaylistsTab() => SavedPlaylistsPanel(
    playlists: _playlists,
    songs: _songs,
    onCreate: _createPlaylist,
    onRename: _renamePlaylist,
    onDelete: _deletePlaylist,
    onRemove: _removeSongFromPlaylist,
    onPlay: (song, songs) => _playSong(song, songs),
    coverPlaceholder: () => _coverPlaceholder(),
  );

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  bool get _canSwipeBack =>
      _showNowPlaying || _bottomNavIndex != 0 || _page == 'albumSongs' || _page == 'artistAlbums';

  void _goBack() {
    setState(() {
      if (_showNowPlaying) {
        _showNowPlaying = false;
        _showLyrics = false;

        // 再生画面から戻る場合は、再生中の曲が属するアルバムの曲一覧を開く
        final song = _currentSong;
        if (song != null) {
          AlbumModel? matchingAlbum;
          for (final album in _albums) {
            final matches = song.albumId != null
                ? album.id == song.albumId
                : album.album == song.album &&
                    album.artist == song.artist;
            if (matches) {
              matchingAlbum = album;
              break;
            }
          }

          if (matchingAlbum != null) {
            _selectedAlbum = matchingAlbum;
            _selectedArtist = null;
            _page = 'albumSongs';
          } else {
            _selectedAlbum = null;
            _page = 'albums';
          }
        }
        return;
      }

      if (_bottomNavIndex == 1 && (_searchAlbum != null || _searchArtist != null)) {
        if (_searchAlbum != null) { _searchAlbum = null; } else { _searchArtist = null; }
        return;
      }
      if (_bottomNavIndex != 0) {
        _bottomNavIndex = _previousBottomNavIndex;
        _previousBottomNavIndex = 0;
        return;
      }
      if (_page == 'albumSongs') {
        _selectedAlbum = null;
        if (_selectedArtist != null) {
          _page = 'artistAlbums';
        } else {
          _page = 'albums';
        }
      } else if (_page == 'artistAlbums') {
        _selectedArtist = null;
        _page = 'artists';
      }
    });
  }

  void _openArtist(ArtistModel artist) {
    setState(() {
      _selectedArtist = artist;
      _selectedAlbum = null;
      _page = 'artistAlbums';
    });
  }

  void _openAlbum(AlbumModel album) {
    setState(() {
      _selectedAlbum = album;
      _page = 'albumSongs';
    });
  }

  void _selectTab(int index) {
    setState(() {
      _bottomNavIndex = 0;
      _showNowPlaying = false;
      _selectedArtist = null;
      _selectedAlbum = null;
      _page = 'albums';
    });
  }

  void _onBottomNavTap(int index) {
    if (index == 0) {
      _selectTab(0);
      return;
    }

    setState(() {
      if (_bottomNavIndex != index) _previousBottomNavIndex = _bottomNavIndex;
      _bottomNavIndex = index;
      _showNowPlaying = false;
    });
  }

  Widget _buildXPostTab() {
    final song = _currentSong;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.ios_share_rounded,
                size: 44,
                color: Color(0xFFC3A0FF),
              ),
              const SizedBox(height: 16),
              const Text(
                '再生中の曲を共有',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              if (song == null)
                Text(
                  '曲を再生すると、ここに共有内容が表示されます。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade400),
                )
              else ...[
                SizedBox(
                  width: 156,
                  height: 156,
                  child: CachedArtworkWidget(
                      id: song.albumId ?? song.id,
                      type: song.albumId == null
                          ? ArtworkType.AUDIO
                          : ArtworkType.ALBUM,
                      artworkFit: BoxFit.cover,
                      nullArtworkWidget: _coverPlaceholder(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  song.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  song.artist ?? 'アーティスト不明',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade400),
                ),
                const SizedBox(height: 3),
                Text(
                  song.album ?? 'アルバム不明',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _shareCurrentSongToX,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('共有する'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF7C4DFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '共有メニューが開きます。共有先を選んでください。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  final _searchController = TextEditingController();
  int _searchCategory = 0;
  AlbumModel? _searchAlbum;
  ArtistModel? _searchArtist;

  Widget _buildSearchTab() {
    final album = _searchAlbum;
    final artist = _searchArtist;
    final query = LibrarySearchQuery(_searchController.text);
    final songs = query.isEmpty
        ? <SongModel>[]
        : _songs.where((s) => query.matchesSong(s.title, s.artist)).toList();
    final albums = query.isEmpty
        ? <AlbumModel>[]
        : _albums.where((a) => query.matchesAlbum(a.album, a.artist)).toList();
    final artists = query.isEmpty
        ? <ArtistModel>[]
        : _artists.where((a) => query.matchesArtist(a.artist)).toList();
    final showSongs = _searchCategory == 0 || _searchCategory == 1;
    final showAlbums = _searchCategory == 0 || _searchCategory == 2;
    final showArtists = _searchCategory == 0 || _searchCategory == 3;
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    );
    Widget albumTile(AlbumModel a) => ListTile(
      leading: SizedBox(width: 52, height: 52, child: CachedArtworkWidget(id: a.id, type: ArtworkType.ALBUM, nullArtworkWidget: _coverPlaceholder())),
      title: Text(a.album, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(a.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: _queueAddMenu(() => _songsForAlbum(a)),
      onTap: () { FocusScope.of(context).unfocus(); setState(() => _searchAlbum = a); },
    );
    if (album != null || artist != null) {
      return Column(children: [
        ListTile(leading: const Icon(Icons.arrow_back), title: Text(album?.album ?? artist!.artist), onTap: () => setState(() {
          if (_searchAlbum != null) { _searchAlbum = null; } else { _searchArtist = null; }
        })),
        Expanded(child: album != null ? _buildSongsList(_songsForAlbum(album)) :
          ListView.builder(itemCount: _albumsForArtist(artist!).length, itemBuilder: (context, i) => albumTile(_albumsForArtist(artist!)[i]))),
      ]);
    }
    final sections = <Widget>[
      if (showSongs && songs.isNotEmpty) ...[
        heading('楽曲 (${songs.length})'),
        for (final song in songs) ListTile(
          selected: _currentSong?.id == song.id,
          leading: SizedBox(width: 52, height: 52, child: CachedArtworkWidget(id: song.albumId ?? song.id, type: song.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM, nullArtworkWidget: _coverPlaceholder())),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${song.artist ?? ''} ・ ${song.album ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: _queueAddMenu(() => [song], playlistSong: song),
          onTap: () { FocusScope.of(context).unfocus(); _playSong(song, songs); },
          onLongPress: () async {
            FocusScope.of(context).unfocus();
            final changed = await showSongLyricsActions(
              context,
              path: song.data,
              title: song.title,
            );
            if (changed && mounted) setState(() => _lyricsRevision++);
          },
        ),
      ],
      if (showAlbums && albums.isNotEmpty) ...[heading('アルバム (${albums.length})'), for (final a in albums) albumTile(a)],
      if (showArtists && artists.isNotEmpty) ...[
        heading('アーティスト (${artists.length})'),
        for (final a in artists) ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(a.artist), onTap: () { FocusScope.of(context).unfocus(); setState(() => _searchArtist = a); }),
      ],
    ];
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: '曲名・アーティスト・アルバム',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_searchController.clear)),
          filled: true, fillColor: const Color(0x554F465F),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
        ),
      )),
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [
        for (var i = 0; i < 4; i++) Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(['すべて','楽曲','アルバム','アーティスト'][i]), selected: _searchCategory == i, onSelected: (_) => setState(() => _searchCategory = i))),
      ])),
      Expanded(child: _loadingLibrary ? const Center(child: CircularProgressIndicator()) :
        sections.isEmpty ? Center(child: Text(query.isEmpty ? '曲名などを入力してください' : '検索結果がありません')) :
        _searchCategory == 2 ? _buildAlbumsList(albums, onAlbumTap: (album) {
          FocusScope.of(context).unfocus();
          setState(() => _searchAlbum = album);
        }) :
        ListView.builder(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 12), itemCount: sections.length, itemBuilder: (context, index) => sections[index])),
    ]);
  }

  Widget _buildPlaceholderTab() {
    if (_bottomNavIndex == 1) return _buildSearchTab();
    if (_bottomNavIndex == 3) return _buildQueueTab();
    if (_bottomNavIndex == 2) {
      return _buildXPostTab();
    }

    late final IconData icon;
    late final String title;
    late final String description;

    switch (_bottomNavIndex) {
      case 1:
        icon = Icons.search_rounded;
        title = '検索';
        description = '検索機能は後から追加します';
        break;
      default:
        icon = Icons.queue_music_rounded;
        title = '再生キュー';
        description = '再生キュー機能は後から追加します';
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: Colors.grey.shade500),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          ),
        ],
      ),
    );
  }

  String get _pageTitle {
    if (_showNowPlaying) return '再生中';

    switch (_page) {
      case 'artistAlbums':
        return _selectedArtist?.artist ?? 'アルバム';
      case 'albumSongs':
        return _selectedAlbum?.album ?? '曲一覧';
      case 'albums':
        return 'アルバム';
      case 'artists':
        return 'アーティスト';
      default:
        return 'すべての曲';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _playerDrag.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _diagnosticLogger.log('APP_WIDGET_DISPOSED');
    for (final subscription in _handlerSubscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_diagnosticLogger.flush());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) artworkImageCache.recordParentBuild();
    final isSubPage =
        _page == 'artistAlbums' || _page == 'albumSongs';

    return Scaffold(
      extendBody: _showNowPlaying || _bottomNavIndex == 0 || _bottomNavIndex == 1,
      appBar: _showNowPlaying
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF30243E),
              surfaceTintColor: Colors.transparent,
              leading: isSubPage
                  ? IconButton(
                      onPressed: _goBack,
                      icon: const Icon(Icons.arrow_back),
                    )
                  : null,
              title: Text(
                _bottomNavIndex == 0
                    ? _pageTitle
                    : _bottomNavIndex == 1
                        ? '検索'
                        : _bottomNavIndex == 2
                            ? '共有'
                            : '再生キュー',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(tooltip: '設定', onPressed: _showBackgroundSettings, icon: const Icon(Icons.settings_outlined)),
                if (kDebugMode)
                  PopupMenuButton<String>(
                    tooltip: '診断ログ',
                    onSelected: _onDiagnosticMenuSelected,
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'share', child: Text('診断ログを共有')),
                      PopupMenuItem(value: 'clear', child: Text('診断ログをクリア')),
                      PopupMenuItem(
                        value: 'artworkStats',
                        child: Text('画像キャッシュ統計を記録'),
                      ),
                    ],
                  ),
                IconButton(
                  tooltip: 'ライブラリを再読み込み',
                  onPressed: _loadingLibrary ? null : _loadLibrary,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: DownSwipeBack(
        enabled: !_showNowPlaying && _canSwipeBack,
        onBack: _goBack,
        child: _showNowPlaying
            ? Stack(
                fit: StackFit.expand,
                children: [
                  if (_artworkBackground && _currentSong != null)
                    IgnorePointer(child: PlayerArtworkBackground(
                      request: ArtworkRequest(id: _currentSong!.albumId ?? _currentSong!.id, type: _currentSong!.albumId == null ? ArtworkType.AUDIO : ArtworkType.ALBUM, size: 500, quality: 100),
                      generation: artworkImageCache.generation,
                    )),
                  Builder(builder: (bodyContext) => Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(bodyContext).bottom),
                    child: ClipRect(
                child: AnimatedBuilder(
                  animation: _playerDrag,
                  child: _buildNowPlayingScreen(),
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, 50 + _playerDrag.value),
                    child: child,
                  ),
                ),
              ),
                  )),
                ],
              )
            : DecoratedBox(
                    decoration: const BoxDecoration(gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Color(0xFF30243E), Color(0xFF222030), Color(0xFF171C29)],
                    )),
                    child: _bottomNavIndex == 0 ? _buildLibraryBody() : _buildPlaceholderTab(),
                  ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_showNowPlaying ? 18 : 26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                decoration: BoxDecoration(
                  gradient: _showNowPlaying ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.12, 0.52, 0.88, 1],
                    colors: [Color(0xC4625C6B), Color(0x99393540), Color(0x99211E28), Color(0x99302939), Color(0xC4494052)],
                  ) : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xB83A3542), Color(0xC91C1A22), Color(0xB82D2638)],
                  ),
                  borderRadius: BorderRadius.circular(_showNowPlaying ? 18 : 26),
                  border: Border.all(color: _showNowPlaying ? const Color(0x88DAD0EA) : const Color(0x55FFFFFF), width: 1),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_showNowPlaying) ...[
                      _buildMiniPlayer(),
                      _buildMiniProgress(),
                    ],
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: _showNowPlaying ? 8 : 5),
                      child: Row(
                        children: [
                          Expanded(child: _buildPillNavItem(index: 0, icon: Icons.library_music_rounded)),
                          Expanded(child: _buildPillNavItem(index: 1, icon: Icons.search_rounded)),
                          Expanded(child: _buildPillNavItem(index: 2, icon: Icons.ios_share_rounded)),
                          Expanded(child: _buildPillNavItem(index: 3, icon: Icons.queue_music_rounded)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniProgress() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: StreamBuilder<Duration?>(
        stream: _player.durationStream,
        builder: (context, duration) => StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, position) {
            final total = duration.data?.inMilliseconds ?? 0;
            final elapsed = position.data?.inMilliseconds ?? 0;
            return LinearProgressIndicator(
              minHeight: 2,
              value: total > 0 ? (elapsed / total).clamp(0.0, 1.0).toDouble() : 0,
              backgroundColor: const Color(0x33FFFFFF),
              color: const Color(0xFFCBB8FF),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPillNavItem({
    required int index,
    required IconData icon,
  }) {
    final selected = !_showNowPlaying && _bottomNavIndex == index && index != 2;

    return Material(
      color: selected ? const Color(0x30CBB8FF) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? const Color(0x55CBB8FF) : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _onBottomNavTap(index),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: _showNowPlaying ? 5 : 8,
            horizontal: 4,
          ),
          child: Icon(
            icon,
            size: _showNowPlaying ? 32 : 26,
            color: selected
                ? const Color(0xFFC3A0FF)
                : const Color(0xFFB9B9BB),
          ),
        ),
      ),
    );
  }

  Widget _buildLibraryBody() {
    if (_loadingLibrary) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null && _songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.music_off, size: 48),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadLibrary,
                icon: const Icon(Icons.refresh),
                label: const Text('もう一度読み込む'),
              ),
            ],
          ),
        ),
      );
    }

    switch (_page) {
      case 'artists':
        return _buildArtistsList();
      case 'albums':
        return _buildAlbumsList(_albums);
      case 'artistAlbums':
        final artist = _selectedArtist;
        if (artist == null) return _buildArtistsList();
        return _buildAlbumsList(_albumsForArtist(artist));
      case 'albumSongs':
        final album = _selectedAlbum;
        if (album == null) return _buildAlbumsList(_albums);
        return _buildSongsList(_songsForAlbum(album));
      default:
        return _buildSongsList(_songs);
    }
  }

  Widget _buildArtistsList() {
    if (_artists.isEmpty) {
      return const Center(
        child: Text('アーティストが見つかりませんでした。'),
      );
    }

    return ListView.builder(
      itemCount: _artists.length,
      itemBuilder: (context, index) {
        final artist = _artists[index];

        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFF292333),
            child: Icon(Icons.person),
          ),
          title: Text(artist.artist),
          subtitle: Text(
            '${artist.numberOfAlbums ?? 0} アルバム ・ '
            '${artist.numberOfTracks ?? 0} 曲',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openArtist(artist),
        );
      },
    );
  }

  Widget _buildAlbumsList(List<AlbumModel> albums, {ValueChanged<AlbumModel>? onAlbumTap}) {
    if (albums.isEmpty) {
      return const Center(
        child: Text('アルバムが見つかりませんでした。'),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.paddingOf(context).bottom),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.72,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => (onAlbumTap ?? _openAlbum)(album),
          onLongPress: () => showModalBottomSheet<void>(context: context, builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(album.album)),
            ListTile(leading: const Icon(Icons.playlist_play), title: const Text('次に再生'), onTap: () { Navigator.pop(sheetContext); _addToPlaybackQueue(_songsForAlbum(album), true); }),
            ListTile(leading: const Icon(Icons.playlist_add), title: const Text('再生キューの最後に追加'), onTap: () { Navigator.pop(sheetContext); _addToPlaybackQueue(_songsForAlbum(album), false); }),
          ]))),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SizedBox(
                    width: double.infinity,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final devicePixelRatio =
                            MediaQuery.of(context).devicePixelRatio;
                        final requestSize = artworkRequestSizeForDisplay(
                          logicalWidth: constraints.maxWidth,
                          logicalHeight: constraints.maxHeight,
                          devicePixelRatio: devicePixelRatio,
                        );
                        final displayPixels =
                            max(constraints.maxWidth, constraints.maxHeight) *
                            devicePixelRatio;
                        final decodeWidth = displayPixels.isFinite
                            ? min(
                                requestSize,
                                max(1, displayPixels.ceil()),
                              ).toInt()
                            : requestSize;

                        return ClipRRect(
                          borderRadius: BorderRadius.circular(6.0),
                          child: CachedArtworkWidget(
                            id: album.id,
                            type: ArtworkType.ALBUM,
                            size: requestSize,
                            quality: 90,
                            artworkWidth: constraints.maxWidth,
                            artworkHeight: constraints.maxHeight,
                            cacheWidth: decodeWidth,
                            artworkQuality: FilterQuality.medium,
                            artworkFit: BoxFit.cover,
                            artworkBorder: BorderRadius.circular(6.0),
                            nullArtworkWidget: _coverPlaceholder(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  album.album,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  '${album.artist ?? 'アーティスト不明'} ・ ${album.numOfSongs} 曲',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSongsList(List<SongModel> songs) {
    if (songs.isEmpty) {
      return const Center(
        child: Text('曲が見つかりませんでした。'),
      );
    }

    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        final isCurrent = _currentSong?.id == song.id;

        return ListTile(
          selected: isCurrent,
          leading: SizedBox(
            width: 52,
            height: 52,
            child: CachedArtworkWidget(
              id: song.albumId ?? song.id,
              type: song.albumId == null
                  ? ArtworkType.AUDIO
                  : ArtworkType.ALBUM,
              nullArtworkWidget: _coverPlaceholder(),
            ),
          ),
          title: Text(
            song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${song.artist ?? 'アーティスト不明'}'
            ' ・ ${song.fileExtension.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _queueAddMenu(() => [song], playlistSong: song),
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? _player.playing;
                  return Icon(
                    isCurrent && playing
                        ? Icons.equalizer
                        : Icons.play_arrow,
                    color: isCurrent && playing
                        ? Colors.deepPurpleAccent
                        : null,
                  );
                },
              ),
            ],
          ),
          onTap: () => _playSong(song, songs),
          onLongPress: () async {
            final changed = await showSongLyricsActions(
              context,
              path: song.data,
              title: song.title,
            );
            if (changed && mounted) setState(() => _lyricsRevision++);
          },
        );
      },
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      color: const Color(0xFF292333),
      alignment: Alignment.center,
      child: const Icon(
        Icons.album,
        size: 32,
        color: Colors.deepPurpleAccent,
      ),
    );
  }

  Widget _buildMiniPlayer() {
    final song = _currentSong;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: song == null
                  ? null
                  : () => setState(() => _showNowPlaying = true),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: song == null
                        ? _coverPlaceholder()
                        : CachedArtworkWidget(
                            id: song.albumId ?? song.id,
                            type: song.albumId == null
                                ? ArtworkType.AUDIO
                                : ArtworkType.ALBUM,
                            nullArtworkWidget: _coverPlaceholder(),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          song?.title ?? '曲を選択してください',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          song?.artist ?? 'MY MUSIC',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '前の曲',
            onPressed: _queue.isEmpty || _loadingTrack
                ? null
                : _previousTrack,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) =>
                _recordPlaybackButtonPointerEvent('miniPlayer', 'down', event),
            onPointerUp: (event) =>
                _recordPlaybackButtonPointerEvent('miniPlayer', 'up', event),
            onPointerCancel: (event) => _recordPlaybackButtonPointerEvent(
              'miniPlayer',
              'cancel',
              event,
            ),
            child: StreamBuilder<PlayerState>(
              stream: _player.playerStateStream,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? _player.playing;
                return IconButton(
                  tooltip: playing ? '一時停止' : '再生',
                  onPressed: _loadingTrack
                      ? null
                      : () => _togglePlayback(source: 'miniPlayer'),
                  icon: Icon(
                    _loadingTrack
                        ? Icons.hourglass_top
                        : playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                  ),
                );
              },
            ),
          ),
          IconButton(
            tooltip: '次の曲',
            onPressed: _queue.isEmpty ? null : _nextTrack,
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildNowPlayingScreen() => NowPlayingPanel(
    song: _currentSong,
    showLyrics: _showLyrics,
    lyricsRevision: _lyricsRevision,
    positions: _player.positionStream,
    currentPosition: () => _player.position,
    onLyricsDiagnostic: (fields) => _diagnosticLogger.log('LYRICS_RESULT', fields: fields),
    onShowLyrics: (value) => setState(() => _showLyrics = value),
    swipeRegion: _playerSwipeRegion,
    utilityButton: _buildPlayerUtilityButton,
    onFullLyrics: _openFullLyrics,
    sleepTimerActive: _sleepTimerActive,
    onSleepTimer: _showSleepTimerDialog,
    shuffleEnabled: _shuffleEnabled,
    onShuffle: _toggleShuffle,
    repeatMode: _repeatMode,
    onRepeat: _cycleRepeat,
    seekBar: _buildSeekBar,
    queueEmpty: _queue.isEmpty,
    onPrevious: _previousTrack,
    onNext: _nextTrack,
    onPointer: _recordPlaybackButtonPointerEvent,
    loadingTrack: _loadingTrack,
    onTogglePlayback: () => _togglePlayback(source: 'nowPlaying'),
    playerStates: _player.playerStateStream,
    audioInfo: _currentAudioInfo,
    error: _error,
  );

  Widget _buildPlayerUtilityButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: icon != Icons.shuffle && icon != Icons.timer_outlined ? Icon(icon, size: 24, color: active ? const Color(0xFFC4B5FD) : Colors.grey.shade400) : SizedBox(
        width: 24, height: 24,
        child: CustomPaint(painter: PlayerUtilityPainter(
          shuffle: icon == Icons.shuffle,
          color: active ? const Color(0xFFC4B5FD) : Colors.grey.shade400,
        )),
      ),
      style: IconButton.styleFrom(
        backgroundColor: active
            ? const Color(0xFF302642)
            : Colors.transparent,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.all(10),
      ),
    );
  }

  Widget _buildSeekBar() {
    return StreamBuilder<Duration?>(
      stream: _player.durationStream,
      builder: (context, durationSnapshot) {
        final duration = durationSnapshot.data ?? Duration.zero;

        return StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final maxMs = duration.inMilliseconds;
            final valueMs = position.inMilliseconds.clamp(
              0,
              maxMs > 0 ? maxMs : 0,
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Slider(
                  value: maxMs > 0 ? valueMs.toDouble() : 0,
                  max: maxMs > 0 ? maxMs.toDouble() : 1,
                  onChanged: maxMs <= 0
                      ? null
                      : (value) {
                          unawaited(
                            _audioHandler
                                .seek(
                                  Duration(milliseconds: value.round()),
                                )
                                .catchError((Object error) {
                                  _diagnosticLogger.log(
                                    'SEEK_CONTROL_ERROR',
                                    fields: {
                                      'errorType': error.runtimeType.toString(),
                                    },
                                  );
                                }),
                          );
                        },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(position),
                        style: const TextStyle(fontSize: 11),
                      ),
                      Text(
                        _formatDuration(duration),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
