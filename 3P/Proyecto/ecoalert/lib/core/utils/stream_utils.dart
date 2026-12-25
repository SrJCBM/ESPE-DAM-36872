import 'dart:async';

extension SwitchMap<T> on Stream<T> {
  /// Sigue el flujo que [convert] crea para el último valor recibido.
  Stream<R> switchMap<R>(Stream<R> Function(T value) convert) {
    StreamSubscription<T>? outer;
    StreamSubscription<R>? inner;
    late final StreamController<R> controller;
    controller = StreamController<R>(
      onListen: () {
        outer = listen((value) {
          unawaited(inner?.cancel());
          inner = convert(value)
              .listen(controller.add, onError: controller.addError);
        }, onError: controller.addError);
      },
      onCancel: () async {
        await outer?.cancel();
        await inner?.cancel();
      },
    );
    return controller.stream;
  }
}
