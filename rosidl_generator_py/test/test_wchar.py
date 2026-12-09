# Copyright 2026 Open Source Robotics Foundation, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

import json
from pathlib import Path

from rosidl_generator_py import generate_py

RESOURCE_DIR = Path(__file__).parents[1] / 'resource'

IDL = """\
module wchar_test {
  module msg {
    struct Wide {
      wchar scalar;
      wchar fixed[3];
      sequence<wchar> unbounded;
      sequence<wchar, 4> bounded;
    };
  };
};
"""


def test_wchar_conversion(tmp_path):
    (tmp_path / 'msg').mkdir()
    (tmp_path / 'msg' / 'Wide.idl').write_text(IDL)
    arguments_file = tmp_path / 'arguments.json'
    arguments_file.write_text(json.dumps({
        'package_name': 'wchar_test',
        'idl_tuples': [f'{tmp_path}:msg/Wide.idl'],
        'output_dir': str(tmp_path / 'out'),
        'template_dir': str(RESOURCE_DIR),
        'target_dependencies': [],
    }))

    generated = generate_py(str(arguments_file), ['rosidl_typesupport_c'])

    support = next(Path(p) for p in generated if p.endswith('_wide_s.c')).read_text()
    # Each of the four conversions reads a character and rejects one that
    # does not fit in the 16 bit C type, instead of leaving the value unset.
    assert support.count('PyUnicode_ReadChar') == 4
    assert support.count('does not fit in 16 bits') == 4
    assert 'assert(false)' not in support
