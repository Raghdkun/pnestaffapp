import 'package:equatable/equatable.dart';

/// The user-facing, layer-agnostic error type carried by [Result]. Blocs pattern
/// match on the concrete subtype (Dart 3 `switch`) to render the right message.
sealed class Failure extends Equatable {
  const new(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  List<Object?> get props => [message, cause];
}

class NetworkFailure extends Failure {
  const new([super.message = 'No internet connection']);
}

class ServerFailure extends Failure {
  const new(super.message, {this.statusCode, super.cause});

  final int? statusCode;

  @override
  List<Object?> get props => [...super.props, statusCode];
}

class CacheFailure extends Failure {
  const new([super.message = 'Cache error']);
}

class AuthFailure extends Failure {
  const new([super.message = 'Authentication failed']);
}

class ValidationFailure extends Failure {
  const new(super.message, {this.fieldErrors});

  final Map<String, List<String>>? fieldErrors;

  @override
  List<Object?> get props => [...super.props, fieldErrors];
}

class UnknownFailure extends Failure {
  const new([super.message = 'Something went wrong']);
}
