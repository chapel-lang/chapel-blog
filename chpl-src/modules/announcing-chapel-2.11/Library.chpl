use Common, CTypes, List;

var instances: list(owned BaseClass?);

// Create and return a class object whose dynamic type depends on `makeSubclass`
export proc prepareClass(makeSubclass: bool): c_ptr(void) {
  var x: owned BaseClass? = if makeSubclass then new DerivedClass()
                                            else new BaseClass();

  const ptrToClass = c_ptrTo(x): c_ptr(void);
  instances.pushBack(x); // store a reference to `x` to keep it alive
  return ptrToClass;
}

// Convert the `ptr` argument to a `BaseClass` and invoke `sayHello()` on it
export proc useClass(ptr: c_ptr(void)) {
  if var x = ptr: unmanaged BaseClass? then
    x.sayHello();
  else
    halt("Got NULL pointer in useClass()");
}
