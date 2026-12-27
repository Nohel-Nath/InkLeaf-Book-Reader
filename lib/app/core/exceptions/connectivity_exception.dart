import 'package:smart_book_reader/smart_book_reader.dart';

class ConnectivityException extends BaseException {
  ConnectivityException()
      : super(
          title: 'No Internet',
          message:
              'No internet connection. Please check your connectivity and try again.',
        );
}
