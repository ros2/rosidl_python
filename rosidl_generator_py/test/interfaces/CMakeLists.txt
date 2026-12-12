# The test interfaces get their own project so that they are generated into a
# Python package that does not shadow rosidl_generator_py itself.
project(rosidl_generator_py_test_msgs)

# Use a custom suffix for the target name here to detect regressions of this:
#   https://github.com/ros2/rosidl_python/issues/11
rosidl_generate_interfaces(${PROJECT_NAME}_custom
  ${test_interface_files_MSG_FILES}
  # Cases not covered by test_interface_files
  msg/BuiltinNamesIdl.idl
  msg/BuiltinTypeSequencesIdl.idl
  msg/StringArrays.msg
  msg/Property.msg
  msg/WChars.idl
  ADD_LINTER_TESTS
  SKIP_INSTALL
)
