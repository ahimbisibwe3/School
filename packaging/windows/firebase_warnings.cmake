
# School app: firebase plugin warnings are not build errors.
foreach(firebase_target firebase_core_plugin firebase_auth_plugin cloud_firestore_plugin)
  if(TARGET ${firebase_target})
    target_compile_options(${firebase_target} PRIVATE /WX- /wd4238)
  endif()
endforeach()

# local_auth_windows still uses <experimental/coroutine>, which newer Visual
# Studio compilers refuse unless told otherwise.
if(TARGET local_auth_windows_plugin)
  target_compile_definitions(local_auth_windows_plugin PRIVATE
    _SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)
endif()
