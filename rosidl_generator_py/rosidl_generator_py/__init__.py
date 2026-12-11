# Copyright 2014-2015 Open Source Robotics Foundation, Inc.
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

from typing import Any
import warnings

from .import_type_support_impl import import_type_support

__all__ = ['generate_py', 'import_type_support']


def __getattr__(name: str) -> Any:
    # Import the code generator lazily, so that importing this package at runtime does not
    # load it.
    if name == 'generate_py':
        warnings.warn(
            "Importing 'generate_py' from 'rosidl_generator_py' is deprecated. "
            "Import it from 'rosidl_generator_py.generate_py_impl' instead.",
            UserWarning, stacklevel=2
        )
        from .generate_py_impl import generate_py
        return generate_py
    raise AttributeError(f'module {__name__!r} has no attribute {name!r}')
