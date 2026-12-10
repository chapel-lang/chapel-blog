module Common {
  class BaseClass {
    proc sayHello() do writeln('Hello from base class!');
  }

  class DerivedClass : BaseClass {
    override proc sayHello() do writeln('Hello from derived class!');
  }
}
