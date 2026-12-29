@# Included from rosidl_generator_py/resource/_idl_support.c.em
#define NPY_NO_DEPRECATED_API NPY_1_7_API_VERSION
@{
from rosidl_pycommon import convert_camel_case_to_lower_case_underscore
from rosidl_generator_py.generate_py_impl import SPECIAL_NESTED_BASIC_TYPES
from rosidl_parser.definition import AbstractNestedType
from rosidl_parser.definition import AbstractSequence
from rosidl_parser.definition import AbstractString
from rosidl_parser.definition import AbstractWString
from rosidl_parser.definition import Array
from rosidl_parser.definition import BasicType
from rosidl_parser.definition import EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME
from rosidl_parser.definition import NamespacedType
from rosidl_parser.definition import UnboundedSequence
from rosidl_parser.definition import SERVICE_RESPONSE_MESSAGE_SUFFIX
from rosidl_parser.definition import SERVICE_REQUEST_MESSAGE_SUFFIX


def primitive_msg_type_to_c(type_):
    from rosidl_generator_c import BASIC_IDL_TYPES_TO_C
    from rosidl_parser.definition import AbstractString
    from rosidl_parser.definition import AbstractWString
    from rosidl_parser.definition import BasicType
    if isinstance(type_, AbstractString):
        return 'rosidl_runtime_c__String'
    if isinstance(type_, AbstractWString):
        return 'rosidl_runtime_c__U16String'
    assert isinstance(type_, BasicType)
    return BASIC_IDL_TYPES_TO_C[type_.typename]


SIGNED_SUBWORD_LIMITS = {
    'int8': ('INT8_MIN', 'INT8_MAX'),
    'int16': ('INT16_MIN', 'INT16_MAX'),
    'int32': ('INT32_MIN', 'INT32_MAX'),
}
UNSIGNED_SUBWORD_LIMITS = {
    'uint8': 'UINT8_MAX',
    'uint16': 'UINT16_MAX',
    'uint32': 'UINT32_MAX',
}


include_parts = [package_name] + list(interface_path.parents[0].parts) + [
    'detail', convert_camel_case_to_lower_case_underscore(interface_path.stem)]
include_base = '/'.join(include_parts)

header_files = [
    'Python.h',
    'stdbool.h',
    'stdint.h',
    'numpy/ndarrayobject.h',
    'rosidl_runtime_c/visibility_control.h',
    include_base + '__struct.h',
    include_base + '__functions.h',
]
}@
@[for header_file in header_files]@
@{
repeated_header_file = header_file in include_directives
}@
@[    if repeated_header_file]@
// already included above
// @
@[    else]@
@[      if header_file == 'numpy/ndarrayobject.h']@
#ifndef _WIN32
# pragma GCC diagnostic push
# pragma GCC diagnostic ignored "-Wunused-function"
#endif
@[      end if]@
@{include_directives.add(header_file)}@
@[    end if]@
@[    if '/' not in header_file]@
#include <@(header_file)>
@[    else]@
#include "@(header_file)"
@[    end if]@
@[    if header_file == 'numpy/ndarrayobject.h' and not repeated_header_file]@
#ifndef _WIN32
# pragma GCC diagnostic pop
#endif
@[    end if]@
@[end for]@
@# Buffer-backed uint8[] fields use the is_rosidl_buffer flag on the sequence struct.

@{
have_not_included_primitive_arrays = True
have_not_included_string = True
have_not_included_wstring = True
nested_types = set()
}@
@[for member in message.structure.members]@
@{
type_ = member.type
if isinstance(type_, AbstractNestedType):
    type_ = type_.value_type
header_files = []
if isinstance(member.type, AbstractNestedType) and have_not_included_primitive_arrays:
    have_not_included_primitive_arrays = False
    header_files += [
        'rosidl_runtime_c/primitives_sequence.h',
        'rosidl_runtime_c/primitives_sequence_functions.h']
if isinstance(type_, AbstractString) and have_not_included_string:
    have_not_included_string = False
    header_files += [
        'rosidl_runtime_c/string.h',
        'rosidl_runtime_c/string_functions.h']
if isinstance(type_, AbstractWString) and have_not_included_wstring:
    have_not_included_wstring = False
    header_files += [
        'rosidl_runtime_c/u16string.h',
        'rosidl_runtime_c/u16string_functions.h']
}@
@[if header_files]@
@[  for header_file in header_files]@
@[    if header_file in include_directives]@
// already included above
// @
@[    else]@
@{include_directives.add(header_file)}@
@[    end if]@
#include "@(header_file)"
@[  end for]@

@[end if]@
@{
if isinstance(member.type, AbstractNestedType) and isinstance(member.type.value_type, NamespacedType):
    nested_types.add((*member.type.value_type.namespaces, member.type.value_type.name))
}@
@[end for]@
@[if nested_types]@
// Nested array functions includes
@[  for type_ in sorted(nested_types)]@
@{
nested_header = '/'.join(type_[:-1] + ('detail', convert_camel_case_to_lower_case_underscore(type_[-1]),))
nested_header += '__functions.h'
}@
@[    if type_[-1].endswith(SERVICE_REQUEST_MESSAGE_SUFFIX) or type_[-1].endswith(SERVICE_RESPONSE_MESSAGE_SUFFIX)]
@# Service request/response messages are included in the srv__struct
@[continue]
@[    elif nested_header in include_directives]@
// already included above
// @
@[    else]@
@{include_directives.add(nested_header)}@
@[    end if]@
#include "@(nested_header)"
@[  end for]@
// end nested array functions include
@[end if]@
@{
msg_typename = '__'.join(message.structure.namespaced_type.namespaced_name())
}@
@
@{
declared_types = set()
}@
@[for member in message.structure.members]@
@{
type_ = member.type
if isinstance(type_, AbstractNestedType):
    type_ = type_.value_type
}@
@[  if isinstance(type_, NamespacedType)]@
@{
type_key = tuple(type_.namespaced_name())
already_declared = type_key in declared_types
declared_types.add(type_key)
}@
@[    if not already_declared]@
@[      if type_.namespaces[0] != package_name]@
ROSIDL_GENERATOR_C_IMPORT
@[      end if]@
bool @('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_from_py(PyObject * _pymsg, void * _ros_message);
@[      if type_.namespaces[0] != package_name]@
ROSIDL_GENERATOR_C_IMPORT
@[      end if]@
PyObject * @('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_to_py(void * raw_ros_message);
@[    end if]@
@[  end if]@
@[end for]@

@{
module_name = '_' + convert_camel_case_to_lower_case_underscore(interface_path.stem)
class_module = '%s.%s' % ('.'.join(message.structure.namespaced_type.namespaces), module_name)
namespaced_type = message.structure.namespaced_type.name
}@
ROSIDL_GENERATOR_C_EXPORT
bool @('__'.join(message.structure.namespaced_type.namespaces + [convert_camel_case_to_lower_case_underscore(message.structure.namespaced_type.name)]))__convert_from_py(PyObject * _pymsg, void * _ros_message)
{
  // check that the passed message is of the expected Python class
  static PyObject * cached_expected_class = NULL;
  if (cached_expected_class == NULL) {
    PyObject * pymessage_module = PyImport_ImportModule("@('.'.join(message.structure.namespaced_type.namespaces)).@(module_name)");
    if (pymessage_module == NULL) {
      return false;
    }
    cached_expected_class = PyObject_GetAttrString(pymessage_module, "@(message.structure.namespaced_type.name)");
    Py_DECREF(pymessage_module);
    if (cached_expected_class == NULL) {
      return false;
    }
  }
  {
    int is_instance = PyObject_IsInstance(_pymsg, cached_expected_class);
    if (is_instance < 0) {
      return false;
    }
    if (is_instance == 0) {
      PyErr_Format(
        PyExc_TypeError, "expected an instance of '@(class_module).@(namespaced_type)', got '%s'",
        Py_TYPE(_pymsg)->tp_name);
      return false;
    }
  }
  // Cache interned attribute names for faster attribute access. The private slot
  // names are used rather than the public property names so that reading a field
  // is a plain slot access instead of a call into the generated property getter.
  // The isinstance check above guarantees that the slots exist.
@[for i, member in enumerate(message.structure.members)]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
  static PyObject * cached_attr_@(member.name) = NULL;
@[end for]@
  static bool cached_attrs_initialized = false;
  if (!cached_attrs_initialized) {
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
    cached_attr_@(member.name) = PyUnicode_InternFromString("_@(member.name)");
@[end for]@
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
    if (cached_attr_@(member.name) == NULL) {
      return false;
    }
@[end for]@
    cached_attrs_initialized = true;
  }
  @(msg_typename) * ros_message = _ros_message;
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
  ros_message->@(member.name) = 0;
@[    continue]@
@[  end if]@
@{
type_ = member.type
if isinstance(type_, AbstractNestedType):
    type_ = type_.value_type
}@
  {  // @(member.name)
    PyObject * field = PyObject_GetAttr(_pymsg, cached_attr_@(member.name));
    if (!field) {
      return false;
    }
@[  if isinstance(type_, NamespacedType)]@
@{
nested_type = '__'.join(type_.namespaced_name())
}@
@[    if isinstance(member.type, AbstractNestedType)]@
    PyObject * seq_field = PySequence_Fast(field, "expected a sequence in '@(member.name)'");
    if (!seq_field) {
      Py_DECREF(field);
      return false;
    }
@[      if isinstance(member.type, AbstractSequence)]@
    Py_ssize_t size = PySequence_Fast_GET_SIZE(seq_field);
    if (!@(nested_type)__Sequence__init(&(ros_message->@(member.name)), size)) {
      PyErr_SetString(PyExc_RuntimeError, "unable to create @(nested_type)__Sequence ros_message");
      Py_DECREF(seq_field);
      Py_DECREF(field);
      return false;
    }
    @(nested_type) * dest = ros_message->@(member.name).data;
@[      else]@
    Py_ssize_t size = @(member.type.size);
    @(nested_type) * dest = ros_message->@(member.name);
@[      end if]@
    for (Py_ssize_t i = 0; i < size; ++i) {
      if (!@('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_from_py(PySequence_Fast_GET_ITEM(seq_field, i), &dest[i])) {
        Py_DECREF(seq_field);
        Py_DECREF(field);
        return false;
      }
    }
    Py_DECREF(seq_field);
@[    else]@
    if (!@('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_from_py(field, &ros_message->@(member.name))) {
      Py_DECREF(field);
      return false;
    }
@[    end if]@
@[  elif isinstance(member.type, AbstractNestedType)]@
@[    if isinstance(member.type, AbstractSequence) and isinstance(member.type.value_type, BasicType)]@
@[      if isinstance(member.type, UnboundedSequence) and member.type.value_type.typename == 'uint8']@
    // Check if the field is an rosidl_buffer.Buffer with a non-CPU backend
    {
      PyObject * backend_attr = PyObject_GetAttrString(field, "backend_type");
      if (backend_attr != NULL) {
        const char * backend_str = PyUnicode_AsUTF8(backend_attr);
        if (backend_str != NULL && strcmp(backend_str, "cpu") != 0) {
          // Non-CPU backend: set is_rosidl_buffer flag instead of copying data
          PyObject * rosidl_buffer_mod = PyImport_ImportModule("rosidl_buffer");
          if (rosidl_buffer_mod != NULL) {
            PyObject * get_ptr_func = PyObject_GetAttrString(rosidl_buffer_mod, "_get_buffer_ptr");
            if (get_ptr_func != NULL) {
              PyObject * ptr_result = PyObject_CallFunctionObjArgs(get_ptr_func, field, NULL);
              if (ptr_result != NULL) {
                uint64_t raw_ptr = PyLong_AsUnsignedLongLong(ptr_result);
                Py_DECREF(ptr_result);
                if (raw_ptr == UINT64_MAX && PyErr_Occurred()) {
                  Py_DECREF(get_ptr_func);
                  Py_DECREF(rosidl_buffer_mod);
                  Py_DECREF(backend_attr);
                  Py_DECREF(field);
                  return false;
                }
                uintptr_t buffer_ptr = (uintptr_t)raw_ptr;
                ros_message->@(member.name).data = (uint8_t *)buffer_ptr;
                ros_message->@(member.name).size = 0;
                ros_message->@(member.name).capacity = 0;
                ros_message->@(member.name).is_rosidl_buffer = true;
                ros_message->@(member.name).owns_rosidl_buffer = false;
              }
              Py_DECREF(get_ptr_func);
            }
            Py_DECREF(rosidl_buffer_mod);
          }
          Py_DECREF(backend_attr);
          Py_DECREF(field);
          // Sentinel is set, skip normal conversion for this field
          goto @(member.name)__done;
        }
        Py_DECREF(backend_attr);
      } else {
        PyErr_Clear();
      }
    }
@[      end if]@
    if (PyObject_CheckBuffer(field)) {
      // Optimization for converting arrays of primitives
      Py_buffer view;
      int rc = PyObject_GetBuffer(field, &view, PyBUF_SIMPLE);
      if (rc < 0) {
        Py_DECREF(field);
        return false;
      }
      Py_ssize_t size = view.len / sizeof(@primitive_msg_type_to_c(member.type.value_type));
      if (!rosidl_runtime_c__@(member.type.value_type.typename)__Sequence__init(&(ros_message->@(member.name)), size)) {
        PyErr_SetString(PyExc_RuntimeError, "unable to create @(member.type.value_type.typename)__Sequence ros_message");
        PyBuffer_Release(&view);
        Py_DECREF(field);
        return false;
      }
      @primitive_msg_type_to_c(member.type.value_type) * dest = ros_message->@(member.name).data;
      rc = PyBuffer_ToContiguous(dest, &view, view.len, 'C');
      if (rc < 0) {
        PyBuffer_Release(&view);
        Py_DECREF(field);
        return false;
      }
      PyBuffer_Release(&view);
    } else {
@[    else]@
    {
@[    end if]@
@[    if isinstance(member.type, Array) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in SPECIAL_NESTED_BASIC_TYPES]@
      // TODO(dirk-thomas) use a better way to check the type before casting
      assert(field->ob_type != NULL);
      assert(field->ob_type->tp_name != NULL);
      assert(strcmp(field->ob_type->tp_name, "numpy.ndarray") == 0);
      PyArrayObject * seq_field = (PyArrayObject *)field;
      Py_INCREF(seq_field);
      assert(PyArray_NDIM(seq_field) == 1);
      assert(PyArray_TYPE(seq_field) == @(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'NPY_').upper()));
@[    else]@
      PyObject * seq_field = PySequence_Fast(field, "expected a sequence in '@(member.name)'");
      if (!seq_field) {
        Py_DECREF(field);
        return false;
      }
@[    end if]@
@[    if isinstance(member.type, AbstractSequence)]@
      Py_ssize_t size = PySequence_Fast_GET_SIZE(seq_field);
@[      if isinstance(member.type.value_type, AbstractString)]@
      if (!rosidl_runtime_c__String__Sequence__init(&(ros_message->@(member.name)), size)) {
        PyErr_SetString(PyExc_RuntimeError, "unable to create String__Sequence ros_message");
        Py_DECREF(seq_field);
        Py_DECREF(field);
        return false;
      }
@[      elif isinstance(member.type.value_type, AbstractWString)]@
      if (!rosidl_runtime_c__U16String__Sequence__init(&(ros_message->@(member.name)), size)) {
        PyErr_SetString(PyExc_RuntimeError, "unable to create U16String__Sequence ros_message");
        Py_DECREF(seq_field);
        Py_DECREF(field);
        return false;
      }
@[      else]@
      if (!rosidl_runtime_c__@(member.type.value_type.typename)__Sequence__init(&(ros_message->@(member.name)), size)) {
        PyErr_SetString(PyExc_RuntimeError, "unable to create @(member.type.value_type.typename)__Sequence ros_message");
        Py_DECREF(seq_field);
        Py_DECREF(field);
        return false;
      }
@[      end if]@
      @primitive_msg_type_to_c(member.type.value_type) * dest = ros_message->@(member.name).data;
@[    else]@
      Py_ssize_t size = @(member.type.size);
      @primitive_msg_type_to_c(member.type.value_type) * dest = ros_message->@(member.name);
@[    end if]@
      for (Py_ssize_t i = 0; i < size; ++i) {
@[    if not isinstance(member.type, Array) or not isinstance(member.type.value_type, BasicType) or member.type.value_type.typename not in SPECIAL_NESTED_BASIC_TYPES]@
        PyObject * item = PySequence_Fast_GET_ITEM(seq_field, i);
        if (!item) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
@[    end if]@
@[    if isinstance(member.type, Array) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in SPECIAL_NESTED_BASIC_TYPES]@
        @primitive_msg_type_to_c(member.type.value_type) tmp = *(@(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'npy_')) *)PyArray_GETPTR1(seq_field, i);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'char']@
        assert(PyUnicode_Check(item));
        PyObject * encoded_item = PyUnicode_AsUTF8String(item);
        if (!encoded_item) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = PyBytes_AS_STRING(encoded_item)[0];
        Py_DECREF(encoded_item);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'wchar']@
        assert(PyUnicode_Check(item));
        Py_UCS4 character = PyUnicode_ReadChar(item, 0);
        if (character > UINT16_MAX) {
          if (!PyErr_Occurred()) {
            PyErr_SetString(PyExc_ValueError, "wchar in '@(member.name)' does not fit in 16 bits");
          }
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = (@(primitive_msg_type_to_c(member.type.value_type)))character;
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'octet']@
        assert(PyBytes_Check(item));
        @primitive_msg_type_to_c(member.type.value_type) tmp = PyBytes_AS_STRING(item)[0];
@[    elif isinstance(member.type.value_type, AbstractString)]@
        assert(PyUnicode_Check(item));
        PyObject * encoded_item = PyUnicode_AsUTF8String(item);
        if (!encoded_item) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        rosidl_runtime_c__String__assignn(&dest[i], PyBytes_AS_STRING(encoded_item), PyBytes_GET_SIZE(encoded_item));
        Py_DECREF(encoded_item);
@[    elif isinstance(member.type.value_type, AbstractWString)]@
        assert(PyUnicode_Check(item));
        // the returned string starts with a BOM mark and uses native byte order
        PyObject * encoded_item = PyUnicode_AsUTF16String(item);
        if (!encoded_item) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        char * buffer;
        Py_ssize_t length;
        int rc = PyBytes_AsStringAndSize(encoded_item, &buffer, &length);
        if (rc) {
          Py_DECREF(encoded_item);
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        // use offset of 2 to skip BOM mark
        bool succeeded = rosidl_runtime_c__U16String__assignn_from_char(&dest[i], buffer + 2, length - 2);
        Py_DECREF(encoded_item);
        if (!succeeded) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'boolean']@
        assert(PyBool_Check(item));
        @primitive_msg_type_to_c(member.type.value_type) tmp = (item == Py_True);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in ('float', 'double')]@
        assert(PyFloat_Check(item));
@[      if member.type.value_type.typename == 'float']@
        @primitive_msg_type_to_c(member.type.value_type) tmp = (float)PyFloat_AS_DOUBLE(item);
@[      else]@
        @primitive_msg_type_to_c(member.type.value_type) tmp = PyFloat_AS_DOUBLE(item);
@[      end if]@
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in (
          'int8',
          'int16',
          'int32',
      )]@
@{
min_limit, max_limit = SIGNED_SUBWORD_LIMITS[member.type.value_type.typename]
}@
        assert(PyLong_Check(item));
        int64_t val = PyLong_AsLongLong(item);
        if (val == -1 && PyErr_Occurred()) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        if (val < @(min_limit) || val > @(max_limit)) {
          PyErr_SetString(
            PyExc_OverflowError,
            "@(member.type.value_type.typename) in '@(member.name)' out of range");
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = (@(primitive_msg_type_to_c(member.type.value_type)))val;
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in (
          'uint8',
          'uint16',
          'uint32',
      )]@
@{
max_limit = UNSIGNED_SUBWORD_LIMITS[member.type.value_type.typename]
}@
        assert(PyLong_Check(item));
        uint64_t val = PyLong_AsUnsignedLongLong(item);
        if (val == UINT64_MAX && PyErr_Occurred()) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        if (val > @(max_limit)) {
          PyErr_SetString(
            PyExc_OverflowError,
            "@(member.type.value_type.typename) in '@(member.name)' out of range");
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = (@(primitive_msg_type_to_c(member.type.value_type)))val;
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'int64']@
        assert(PyLong_Check(item));
        int64_t val = PyLong_AsLongLong(item);
        if (val == -1 && PyErr_Occurred()) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = val;
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'uint64']@
        assert(PyLong_Check(item));
        uint64_t val = PyLong_AsUnsignedLongLong(item);
        if (val == UINT64_MAX && PyErr_Occurred()) {
          Py_DECREF(seq_field);
          Py_DECREF(field);
          return false;
        }
        @primitive_msg_type_to_c(member.type.value_type) tmp = val;
@[    end if]@
@[    if isinstance(member.type.value_type, BasicType)]@
        memcpy(&dest[i], &tmp, sizeof(@primitive_msg_type_to_c(member.type.value_type)));
@[    end if]@
      }
      Py_DECREF(seq_field);
    }
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'char']@
    assert(PyUnicode_Check(field));
    PyObject * encoded_field = PyUnicode_AsUTF8String(field);
    if (!encoded_field) {
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = PyBytes_AS_STRING(encoded_field)[0];
    Py_DECREF(encoded_field);
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'wchar']@
    assert(PyUnicode_Check(field));
    Py_UCS4 character = PyUnicode_ReadChar(field, 0);
    if (character > UINT16_MAX) {
      if (!PyErr_Occurred()) {
        PyErr_SetString(PyExc_ValueError, "wchar in '@(member.name)' does not fit in 16 bits");
      }
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = (@(primitive_msg_type_to_c(member.type)))character;
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'octet']@
    assert(PyBytes_Check(field));
    ros_message->@(member.name) = PyBytes_AS_STRING(field)[0];
@[  elif isinstance(member.type, AbstractString)]@
    assert(PyUnicode_Check(field));
    PyObject * encoded_field = PyUnicode_AsUTF8String(field);
    if (!encoded_field) {
      Py_DECREF(field);
      return false;
    }
    rosidl_runtime_c__String__assignn(&ros_message->@(member.name), PyBytes_AS_STRING(encoded_field), PyBytes_GET_SIZE(encoded_field));
    Py_DECREF(encoded_field);
@[  elif isinstance(member.type, AbstractWString)]@
    assert(PyUnicode_Check(field));
    // the returned string starts with a BOM mark and uses native byte order
    PyObject * encoded_field = PyUnicode_AsUTF16String(field);
    if (!encoded_field) {
      Py_DECREF(field);
      return false;
    }
    char * buffer;
    Py_ssize_t length;
    int rc = PyBytes_AsStringAndSize(encoded_field, &buffer, &length);
    if (rc) {
      Py_DECREF(encoded_field);
      Py_DECREF(field);
      return false;
    }
    // use offset of 2 to skip BOM mark
    {
      bool succeeded = rosidl_runtime_c__U16String__assignn_from_char(&ros_message->@(member.name), buffer + 2, length - 2);
      Py_DECREF(encoded_field);
      if (!succeeded) {
        Py_DECREF(field);
        return false;
      }
    }
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'boolean']@
    assert(PyBool_Check(field));
    ros_message->@(member.name) = (Py_True == field);
@[  elif isinstance(member.type, BasicType) and member.type.typename in ('float', 'double')]@
    assert(PyFloat_Check(field));
@[    if member.type.typename == 'float']@
    ros_message->@(member.name) = (float)PyFloat_AS_DOUBLE(field);
@[    else]@
    ros_message->@(member.name) = PyFloat_AS_DOUBLE(field);
@[    end if]@
@[  elif isinstance(member.type, BasicType) and member.type.typename in (
        'int8',
        'int16',
        'int32',
    )]@
@{
min_limit, max_limit = SIGNED_SUBWORD_LIMITS[member.type.typename]
}@
    assert(PyLong_Check(field));
    int64_t val = PyLong_AsLongLong(field);
    if (val == -1 && PyErr_Occurred()) {
      Py_DECREF(field);
      return false;
    }
    if (val < @(min_limit) || val > @(max_limit)) {
      PyErr_SetString(
        PyExc_OverflowError,
        "@(member.type.typename) in '@(member.name)' out of range");
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = (@(primitive_msg_type_to_c(member.type)))val;
@[  elif isinstance(member.type, BasicType) and member.type.typename in (
        'uint8',
        'uint16',
        'uint32',
    )]@
@{
max_limit = UNSIGNED_SUBWORD_LIMITS[member.type.typename]
}@
    assert(PyLong_Check(field));
    uint64_t val = PyLong_AsUnsignedLongLong(field);
    if (val == UINT64_MAX && PyErr_Occurred()) {
      Py_DECREF(field);
      return false;
    }
    if (val > @(max_limit)) {
      PyErr_SetString(
        PyExc_OverflowError,
        "@(member.type.typename) in '@(member.name)' out of range");
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = (@(primitive_msg_type_to_c(member.type)))val;
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'int64']@
    assert(PyLong_Check(field));
    int64_t val = PyLong_AsLongLong(field);
    if (val == -1 && PyErr_Occurred()) {
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = val;
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'uint64']@
    assert(PyLong_Check(field));
    uint64_t val = PyLong_AsUnsignedLongLong(field);
    if (val == UINT64_MAX && PyErr_Occurred()) {
      Py_DECREF(field);
      return false;
    }
    ros_message->@(member.name) = val;
@[  else]@
    assert(false);
@[  end if]@
    Py_DECREF(field);
  }
@[  if isinstance(member.type, UnboundedSequence) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'uint8']@
@(member.name)__done:
  ;
@[  end if]@
@[end for]@

  return true;
}

ROSIDL_GENERATOR_C_EXPORT
PyObject * @('__'.join(message.structure.namespaced_type.namespaces + [convert_camel_case_to_lower_case_underscore(message.structure.namespaced_type.name)]))__convert_to_py(void * raw_ros_message)
{
  static PyObject * cached_pymessage_class = NULL;
  static PyObject * cached_py_attr__check_fields = NULL;
  static PyObject * cached_check_fields_default = NULL;
  PyObject * _pymessage = NULL;
  if (cached_pymessage_class == NULL) {
    PyObject * pymessage_module = PyImport_ImportModule("@('.'.join(message.structure.namespaced_type.namespaces)).@(module_name)");
    assert(pymessage_module);
    if (pymessage_module == NULL) {
      return NULL;
    }
    // Mirror the value __init__ would store in the _check_fields slot. The module
    // global is read rather than the environment variable directly because Python
    // evaluates it once at import time and it must not change afterwards.
    PyObject * check_fields_setting = PyObject_GetAttrString(pymessage_module, "ros_python_check_fields");
    assert(check_fields_setting);
    if (check_fields_setting == NULL) {
      Py_DECREF(pymessage_module);
      return NULL;
    }
    cached_check_fields_default = PyBool_FromLong(
      PyUnicode_Check(check_fields_setting) &&
      PyUnicode_CompareWithASCIIString(check_fields_setting, "1") == 0);
    Py_DECREF(check_fields_setting);
    cached_py_attr__check_fields = PyUnicode_InternFromString("_check_fields");
    assert(cached_py_attr__check_fields);
    assert(cached_check_fields_default);
    if (cached_check_fields_default == NULL || cached_py_attr__check_fields == NULL) {
      Py_DECREF(pymessage_module);
      return NULL;
    }
    cached_pymessage_class = PyObject_GetAttrString(pymessage_module, "@(message.structure.namespaced_type.name)");
    Py_DECREF(pymessage_module);
    assert(cached_pymessage_class);
    if (cached_pymessage_class == NULL) {
      return NULL;
    }
  }
  // Cache interned attribute names for faster attribute access. The private slot
  // names are used rather than the public property names so that assigning a field
  // is a plain slot write instead of a call into the generated property setter.
  // The values below are built by this function and are correct by construction,
  // so the type assertions those setters perform would be pure overhead.
  // The numpy and array.array helpers used to build the special nested basic type
  // fields are cached alongside. All of it is initialized before the instance is
  // allocated so that no partially built message has to be cleaned up on failure,
  // and the flag is set last so that a failed attempt is retried from scratch.
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
  static PyObject * cached_py_attr_@(member.name) = NULL;
@[  if isinstance(member.type, AbstractNestedType) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in SPECIAL_NESTED_BASIC_TYPES]@
@[    if isinstance(member.type, Array)]@
  static PyObject * cached_numpy_empty_@(member.name) = NULL;
  static PyObject * cached_numpy_args_@(member.name) = NULL;
  static PyObject * cached_numpy_kwargs_@(member.name) = NULL;
@[    elif isinstance(member.type, AbstractSequence)]@
  static PyObject * cached_array_type_@(member.name) = NULL;
  static PyObject * cached_array_typecode_@(member.name) = NULL;
@[    end if]@
@[  end if]@
@[end for]@
  static bool cached_py_attrs_initialized = false;
  if (!cached_py_attrs_initialized) {
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
    if (cached_py_attr_@(member.name) == NULL) {
      cached_py_attr_@(member.name) = PyUnicode_InternFromString("_@(member.name)");
      assert(cached_py_attr_@(member.name));
      if (cached_py_attr_@(member.name) == NULL) {
        return NULL;
      }
    }
@[  if isinstance(member.type, AbstractNestedType) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in SPECIAL_NESTED_BASIC_TYPES]@
@[    if isinstance(member.type, Array)]@
    // The numpy C API table is never initialized in this translation unit, so
    // PyArray_SimpleNew is not available and numpy.empty is called instead.
    if (cached_numpy_empty_@(member.name) == NULL) {
      PyObject * numpy_module = PyImport_ImportModule("numpy");
      assert(numpy_module);
      if (numpy_module == NULL) {
        return NULL;
      }
      PyObject * dtype = PyObject_GetAttrString(numpy_module, "@(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', ''))");
      PyObject * numpy_empty = PyObject_GetAttrString(numpy_module, "empty");
      Py_DECREF(numpy_module);
      assert(dtype);
      assert(numpy_empty);
      if (dtype == NULL || numpy_empty == NULL) {
        Py_XDECREF(dtype);
        Py_XDECREF(numpy_empty);
        return NULL;
      }
      PyObject * numpy_args = Py_BuildValue("(n)", (Py_ssize_t)@(member.type.size));
      PyObject * numpy_kwargs = Py_BuildValue("{s:O}", "dtype", dtype);
      Py_DECREF(dtype);
      assert(numpy_args);
      assert(numpy_kwargs);
      if (numpy_args == NULL || numpy_kwargs == NULL) {
        Py_XDECREF(numpy_args);
        Py_XDECREF(numpy_kwargs);
        Py_DECREF(numpy_empty);
        return NULL;
      }
      cached_numpy_args_@(member.name) = numpy_args;
      cached_numpy_kwargs_@(member.name) = numpy_kwargs;
      // assigned last as it guards the block
      cached_numpy_empty_@(member.name) = numpy_empty;
    }
@[    elif isinstance(member.type, AbstractSequence)]@
    if (cached_array_type_@(member.name) == NULL) {
      PyObject * array_module = PyImport_ImportModule("array");
      assert(array_module);
      if (array_module == NULL) {
        return NULL;
      }
      PyObject * array_type = PyObject_GetAttrString(array_module, "array");
      Py_DECREF(array_module);
      PyObject * array_typecode = PyUnicode_InternFromString("@(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['type_code'])");
      assert(array_type);
      assert(array_typecode);
      if (array_type == NULL || array_typecode == NULL) {
        Py_XDECREF(array_type);
        Py_XDECREF(array_typecode);
        return NULL;
      }
      cached_array_typecode_@(member.name) = array_typecode;
      // assigned last as it guards the block
      cached_array_type_@(member.name) = array_type;
    }
@[    end if]@
@[  end if]@
@[end for]@
    cached_py_attrs_initialized = true;
  }
  // Allocate the instance without running __init__, which would recursively build
  // a default value for every field only for all of them to be overwritten below.
  // The message classes define __slots__ and have no __dict__, so every slot has
  // to be assigned here, including _check_fields.
  {
    PyTypeObject * message_type = (PyTypeObject *)cached_pymessage_class;
    _pymessage = message_type->tp_alloc(message_type, 0);
    if (!_pymessage) {
      return NULL;
    }
    if (PyObject_SetAttr(_pymessage, cached_py_attr__check_fields, cached_check_fields_default)) {
      Py_DECREF(_pymessage);
      return NULL;
    }
  }
@[if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
  (void)raw_ros_message;
@[else]@
  @(msg_typename) * ros_message = (@(msg_typename) *)raw_ros_message;
@[end if]@
@[for member in message.structure.members]@
@[  if len(message.structure.members) == 1 and member.name == EMPTY_STRUCTURE_REQUIRED_MEMBER_NAME]@
@[    continue]@
@[  end if]@
@{
type_ = member.type
if isinstance(type_, AbstractNestedType):
    type_ = type_.value_type
}@
  {  // @(member.name)
    PyObject * field = NULL;
@[ if isinstance(member.type, AbstractNestedType) and isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in SPECIAL_NESTED_BASIC_TYPES]@
@[    if isinstance(member.type, Array)]@
    // Create the numpy array that __init__ used to provide. Since the whole array
    // is overwritten below there is no need to zero it first.
    field = PyObject_Call(
      cached_numpy_empty_@(member.name),
      cached_numpy_args_@(member.name),
      cached_numpy_kwargs_@(member.name));
    if (!field) {
      Py_DECREF(_pymessage);
      return NULL;
    }
    assert(field->ob_type != NULL);
    assert(field->ob_type->tp_name != NULL);
    assert(strcmp(field->ob_type->tp_name, "numpy.ndarray") == 0);
    PyArrayObject * seq_field = (PyArrayObject *)field;
    assert(PyArray_NDIM(seq_field) == 1);
    assert(PyArray_TYPE(seq_field) == @(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'NPY_').upper()));
    assert(sizeof(@(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'npy_'))) == sizeof(@primitive_msg_type_to_c(member.type.value_type)));
    @(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'npy_')) * dst = (@(SPECIAL_NESTED_BASIC_TYPES[member.type.value_type.typename]['dtype'].replace('numpy.', 'npy_')) *)PyArray_GETPTR1(seq_field, 0);
    @primitive_msg_type_to_c(member.type.value_type) * src = &(ros_message->@(member.name)[0]);
    memcpy(dst, src, @(member.type.size) * sizeof(@primitive_msg_type_to_c(member.type.value_type)));
    {
      int rc = PyObject_SetAttr(_pymessage, cached_py_attr_@(member.name), field);
      Py_DECREF(field);
      if (rc) {
        Py_DECREF(_pymessage);
        return NULL;
      }
    }
@[    elif isinstance(member.type, AbstractSequence)]@
@[      if isinstance(member.type, UnboundedSequence) and member.type.value_type.typename == 'uint8']@
    if (ros_message->@(member.name).is_rosidl_buffer) {
      // The RMW deserialized into a vendor-backed buffer — wrap it in a Python Buffer.
      // All C++ operations go through the rosidl_buffer._rosidl_buffer_py module since this
      // file is compiled as C.
      PyObject * rosidl_buffer_internal = PyImport_ImportModule("rosidl_buffer");
      if (rosidl_buffer_internal != NULL) {
        PyObject * take_func = PyObject_GetAttrString(rosidl_buffer_internal, "_take_buffer_from_ptr");
        if (take_func != NULL) {
          PyObject * ptr_arg = PyLong_FromUnsignedLongLong(
            (uint64_t)(uintptr_t)ros_message->@(member.name).data);
          field = PyObject_CallFunctionObjArgs(take_func, ptr_arg, NULL);
          Py_XDECREF(ptr_arg);
          Py_DECREF(take_func);
          if (field != NULL) {
            // Ownership transferred to Python — clear the C sequence immediately
            ros_message->@(member.name).data = NULL;
            ros_message->@(member.name).size = 0;
            ros_message->@(member.name).capacity = 0;
            ros_message->@(member.name).is_rosidl_buffer = false;
            ros_message->@(member.name).owns_rosidl_buffer = false;
          }
        }
        Py_DECREF(rosidl_buffer_internal);
      }
      if (field == NULL) {
        Py_DECREF(_pymessage);
        return NULL;
      }
      // Set the Buffer on the Python message object
      if (PyObject_SetAttr(_pymessage, cached_py_attr_@(member.name), field) == -1) {
        Py_DECREF(field);
        Py_DECREF(_pymessage);
        return NULL;
      }
      Py_DECREF(field);
    } else {
@[      end if]@
@{bi = '  ' if (isinstance(member.type, UnboundedSequence) and member.type.value_type.typename == 'uint8') else ''}@
@(bi)    // Create the array.array that __init__ used to provide. Building it straight
@(bi)    // from the raw bytes replaces the previous sequence of a getattr, an itemsize
@(bi)    // check, a pop() loop to discard the default values and a frombytes() call.
@(bi)    // array.array interprets a bytes initializer as machine values, so the
@(bi)    // itemsize of the typecode has to match the C type for the length to be right.
@(bi)    {
@(bi)      // the data pointer may be NULL for an empty sequence, which is fine here
@(bi)      // because only a zero length is derived from it in that case
@(bi)      PyObject * data = PyBytes_FromStringAndSize(
@(bi)        (const char *)ros_message->@(member.name).data,
@(bi)        ros_message->@(member.name).size * sizeof(@primitive_msg_type_to_c(member.type.value_type)));
@(bi)      if (!data) {
@(bi)        Py_DECREF(_pymessage);
@(bi)        return NULL;
@(bi)      }
@(bi)      field = PyObject_CallFunctionObjArgs(
@(bi)        cached_array_type_@(member.name), cached_array_typecode_@(member.name), data, NULL);
@(bi)      Py_DECREF(data);
@(bi)      if (!field) {
@(bi)        Py_DECREF(_pymessage);
@(bi)        return NULL;
@(bi)      }
@(bi)      assert(PySequence_Size(field) == (Py_ssize_t)ros_message->@(member.name).size);
@(bi)    }
@(bi)    {
@(bi)      int rc = PyObject_SetAttr(_pymessage, cached_py_attr_@(member.name), field);
@(bi)      Py_DECREF(field);
@(bi)      if (rc) {
@(bi)        Py_DECREF(_pymessage);
@(bi)        return NULL;
@(bi)      }
@(bi)    }
@[      if isinstance(member.type, UnboundedSequence) and member.type.value_type.typename == 'uint8']@
    }  // end else (non-buffer path)
@[      end if]@
@[    end if]@
@[ else]@
@[  if isinstance(type_, NamespacedType)]@
@{
nested_type = '__'.join(type_.namespaced_name())
}@
@[    if isinstance(member.type, AbstractNestedType)]@
@[      if isinstance(member.type, AbstractSequence)]@
    size_t size = ros_message->@(member.name).size;
@[      else]@
    size_t size = @(member.type.size);
@[      end if]@
    field = PyList_New(size);
    if (!field) {
      Py_DECREF(_pymessage);
      return NULL;
    }
    @(nested_type) * item;
    for (size_t i = 0; i < size; ++i) {
@[      if isinstance(member.type, AbstractSequence)]@
      item = &(ros_message->@(member.name).data[i]);
@[      else]@
      item = &(ros_message->@(member.name)[i]);
@[      end if]@
      PyObject * pyitem = @('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_to_py(item);
      if (!pyitem) {
        Py_DECREF(field);
        Py_DECREF(_pymessage);
        return NULL;
      }
      int rc = PyList_SetItem(field, i, pyitem);
      (void)rc;
      assert(rc == 0);
    }
    assert(PySequence_Check(field));
@[    else]@
    field = @('__'.join(type_.namespaces + [convert_camel_case_to_lower_case_underscore(type_.name)]))__convert_to_py(&ros_message->@(member.name));
    if (!field) {
      Py_DECREF(_pymessage);
      return NULL;
    }
@[    end if]@
@[  elif isinstance(member.type, AbstractNestedType)]@
@[    if isinstance(member.type, AbstractSequence)]@
    size_t size = ros_message->@(member.name).size;
    @primitive_msg_type_to_c(member.type.value_type) * src = ros_message->@(member.name).data;
@[    else]@
    size_t size = @(member.type.size);
    @primitive_msg_type_to_c(member.type.value_type) * src = ros_message->@(member.name);
@[    end if]@
    field = PyList_New(size);
    if (!field) {
      Py_DECREF(_pymessage);
      return NULL;
    }
    for (size_t i = 0; i < size; ++i) {
@[    if isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in ('char', 'wchar')]@
      int rc = PyList_SetItem(field, i, Py_BuildValue("C", src[i]));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'octet']@
      int rc = PyList_SetItem(field, i, PyBytes_FromStringAndSize((const char *)&src[i], 1));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, AbstractString)]@
      PyObject * decoded_item = PyUnicode_DecodeUTF8(src[i].data, src[i].size, "replace");
      if (!decoded_item) {
        Py_DECREF(field);
        Py_DECREF(_pymessage);
        return NULL;
      }
      int rc = PyList_SetItem(field, i, decoded_item);
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, AbstractWString)]@
      int byteorder = 0;
      PyObject * decoded_item = PyUnicode_DecodeUTF16((const char *)src[i].data, src[i].size * sizeof(uint16_t), NULL, &byteorder);
      if (!decoded_item) {
        Py_DECREF(field);
        Py_DECREF(_pymessage);
        return NULL;
      }
      int rc = PyList_SetItem(field, i, decoded_item);
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'boolean']@
@# using PyBool_FromLong because PyList_SetItem will steal ownership of the passed item
      int rc = PyList_SetItem(field, i, PyBool_FromLong(src[i] ? 1 : 0));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in ('float', 'double')]@
      int rc = PyList_SetItem(field, i, PyFloat_FromDouble(src[i]));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in (
        'int8',
        'int16',
        'int32',
    )]@
      int rc = PyList_SetItem(field, i, PyLong_FromLong(src[i]));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename in (
        'uint8',
        'uint16',
        'uint32',
    )]@
      int rc = PyList_SetItem(field, i, PyLong_FromUnsignedLong(src[i]));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'int64']@
      int rc = PyList_SetItem(field, i, PyLong_FromLongLong(src[i]));
      (void)rc;
      assert(rc == 0);
@[    elif isinstance(member.type.value_type, BasicType) and member.type.value_type.typename == 'uint64']@
      int rc = PyList_SetItem(field, i, PyLong_FromUnsignedLongLong(src[i]));
      (void)rc;
      assert(rc == 0);
@[    end if]@
    }
    assert(PySequence_Check(field));
@[  elif isinstance(member.type, BasicType) and member.type.typename in ('char', 'wchar')]@
    field = Py_BuildValue("C", ros_message->@(member.name));
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'octet']@
    field = PyBytes_FromStringAndSize((const char *)&ros_message->@(member.name), 1);
@[  elif isinstance(member.type, AbstractString)]@
    field = PyUnicode_DecodeUTF8(
      ros_message->@(member.name).data,
      ros_message->@(member.name).size,
      "replace");
@[  elif isinstance(member.type, AbstractWString)]@
    int byteorder = 0;
    field = PyUnicode_DecodeUTF16(
      (const char *)ros_message->@(member.name).data,
      ros_message->@(member.name).size * sizeof(uint16_t),
      NULL, &byteorder);
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'boolean']@
@# using PyBool_FromLong allows treating the variable uniformly by calling Py_DECREF on it later
    field = PyBool_FromLong(ros_message->@(member.name) ? 1 : 0);
@[  elif isinstance(member.type, BasicType) and member.type.typename in ('float', 'double')]@
    field = PyFloat_FromDouble(ros_message->@(member.name));
@[  elif isinstance(member.type, BasicType) and member.type.typename in (
        'int8',
        'int16',
        'int32',
    )]@
    field = PyLong_FromLong(ros_message->@(member.name));
@[  elif isinstance(member.type, BasicType) and member.type.typename in (
        'uint8',
        'uint16',
        'uint32',
    )]@
    field = PyLong_FromUnsignedLong(ros_message->@(member.name));
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'int64']@
    field = PyLong_FromLongLong(ros_message->@(member.name));
@[  elif isinstance(member.type, BasicType) and member.type.typename == 'uint64']@
    field = PyLong_FromUnsignedLongLong(ros_message->@(member.name));
@[  else]@
    assert(false);
@[  end if]@
    if (!field) {
      Py_DECREF(_pymessage);
      return NULL;
    }
    {
      int rc = PyObject_SetAttr(_pymessage, cached_py_attr_@(member.name), field);
      Py_DECREF(field);
      if (rc) {
        Py_DECREF(_pymessage);
        return NULL;
      }
    }
@[ end if]@
  }
@[end for]@

  // ownership of _pymessage is transferred to the caller
  return _pymessage;
}
