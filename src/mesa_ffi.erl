-module(mesa_ffi).

-export([
    start/0,
    stop/0,
    create_schema/0,
    delete_schema/0,
    do_transaction/1,
    create_set/2,
    create_bag/2,
    delete_table/1,
    dirty_insert/2,
    dirty_insert_list/2,
    dirty_insert_new/3,
    dirty_lookup_set/2,
    dirty_lookup_bag/2,
    dirty_member/2,
    dirty_delete_key/2,
    dirty_delete_object/3,
    dirty_delete_all/1,
    dirty_to_list/1,
    dirty_fold/3,
    dirty_size/1,
    dirty_update_counter/3,
    table_info/1,
    wait_for_tables/2,
    cleanup_mnesia_dir/0
]).

%% --- Lifecycle ---

start() ->
    case mnesia:start() of
        ok -> {ok, nil};
        {error, Reason} -> {error, translate_error(Reason)}
    end.

stop() ->
    stopped = mnesia:stop(),
    {ok, nil}.

create_schema() ->
    case mnesia:create_schema([node()]) of
        ok -> {ok, nil};
        {error, {_, {already_exists, _}}} -> {ok, nil};
        {error, Reason} -> {error, {schema_error, format_reason(Reason)}}
    end.

delete_schema() ->
    case mnesia:delete_schema([node()]) of
        ok -> {ok, nil};
        {error, Reason} -> {error, {schema_error, format_reason(Reason)}}
    end.

%% --- Transactions ---

do_transaction(Fun) ->
    case mnesia:transaction(Fun) of
        {atomic, Result} -> {ok, Result};
        {aborted, Reason} -> {error, {transaction_aborted, format_reason(Reason)}}
    end.

%% --- Table Creation ---

create_set(Name, StorageMode) ->
    create_table(Name, set, StorageMode).

create_bag(Name, StorageMode) ->
    create_table(Name, bag, StorageMode).

create_table(Name, Type, StorageMode) ->
    TabName = binary_to_atom(Name, utf8),
    StorageOpt = storage_opt(StorageMode),
    Opts = [
        {type, Type},
        {attributes, [key, value]},
        StorageOpt
    ],
    case mnesia:create_table(TabName, Opts) of
        {atomic, ok} -> {ok, TabName};
        {aborted, {already_exists, TabName}} -> {error, table_already_exists};
        {aborted, Reason} -> {error, translate_error(Reason)}
    end.

delete_table(TabName) ->
    case mnesia:delete_table(TabName) of
        {atomic, ok} -> {ok, nil};
        {aborted, {no_exists, _}} -> {error, table_does_not_exist};
        {aborted, Reason} -> {error, translate_error(Reason)}
    end.

%% --- Storage mode conversion ---

storage_opt(ram_copies) -> {ram_copies, [node()]};
storage_opt(disc_copies) -> {disc_copies, [node()]};
storage_opt(disc_only_copies) -> {disc_only_copies, [node()]}.

%% --- Dirty Operations ---

dirty_insert(TabName, Object) ->
    try
        ok = mnesia:dirty_write(TabName, to_record(TabName, Object)),
        {ok, nil}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        exit:{aborted, Reason} -> {error, translate_error(Reason)};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_insert_list(TabName, Objects) ->
    try
        lists:foreach(
            fun(Obj) ->
                ok = mnesia:dirty_write(TabName, to_record(TabName, Obj))
            end,
            Objects
        ),
        {ok, nil}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_insert_new(TabName, Key, Value) ->
    try
        case mnesia:dirty_read(TabName, Key) of
            [] ->
                ok = mnesia:dirty_write(TabName, {TabName, Key, Value}),
                {ok, nil};
            [_|_] ->
                {error, key_already_present}
        end
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_lookup_set(TabName, Key) ->
    try
        case mnesia:dirty_read(TabName, Key) of
            [{_, _, Value}] -> {ok, Value};
            [] -> {error, not_found};
            [_|_] -> {ok, element(3, hd(mnesia:dirty_read(TabName, Key)))}
        end
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_lookup_bag(TabName, Key) ->
    try
        Records = mnesia:dirty_read(TabName, Key),
        Values = [element(3, R) || R <- Records],
        {ok, Values}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_member(TabName, Key) ->
    try
        case mnesia:dirty_read(TabName, Key) of
            [] -> {ok, false};
            [_|_] -> {ok, true}
        end
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_delete_key(TabName, Key) ->
    try
        ok = mnesia:dirty_delete(TabName, Key),
        {ok, nil}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_delete_object(TabName, Key, Value) ->
    try
        ok = mnesia:dirty_delete_object(TabName, {TabName, Key, Value}),
        {ok, nil}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_delete_all(TabName) ->
    try
        mnesia:clear_table(TabName),
        {ok, nil}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_to_list(TabName) ->
    try
        Records = mnesia:dirty_match_object(TabName, {TabName, '_', '_'}),
        Pairs = [{K, V} || {_, K, V} <- Records],
        {ok, Pairs}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_fold(TabName, Acc0, Fun) ->
    try
        Result = mnesia:activity(
            async_dirty,
            fun() ->
                mnesia:foldl(
                    fun({_, K, V}, Acc) -> Fun(Acc, K, V) end,
                    Acc0,
                    TabName
                )
            end
        ),
        {ok, Result}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_size(TabName) ->
    try
        {ok, mnesia:table_info(TabName, size)}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

dirty_update_counter(TabName, Key, Amount) ->
    try
        NewValue = mnesia:dirty_update_counter(TabName, Key, Amount),
        {ok, NewValue}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

%% --- Table Info ---

table_info(TabName) ->
    try
        Size = mnesia:table_info(TabName, size),
        Memory = mnesia:table_info(TabName, memory),
        Storage = get_storage_mode(TabName),
        {ok, {table_info, Size, Storage, Memory}}
    catch
        exit:{aborted, {no_exists, _}} -> {error, table_does_not_exist};
        _:Reason -> {error, translate_error(Reason)}
    end.

get_storage_mode(TabName) ->
    Node = node(),
    case mnesia:table_info(TabName, disc_only_copies) of
        Nodes when is_list(Nodes) ->
            case lists:member(Node, Nodes) of
                true -> disc_only_copies;
                false ->
                    case mnesia:table_info(TabName, disc_copies) of
                        Nodes2 when is_list(Nodes2) ->
                            case lists:member(Node, Nodes2) of
                                true -> disc_copies;
                                false -> ram_copies
                            end
                    end
            end
    end.

%% --- Wait for Tables ---

wait_for_tables(TableNames, Timeout) ->
    Atoms = [binary_to_atom(N, utf8) || N <- TableNames],
    case mnesia:wait_for_tables(Atoms, Timeout) of
        ok -> {ok, nil};
        {timeout, _} -> {error, {erlang_error, <<"timeout waiting for tables">>}};
        {error, Reason} -> {error, translate_error(Reason)}
    end.

%% --- Helpers ---

to_record(TabName, {Key, Value}) ->
    {TabName, Key, Value}.

format_reason(Reason) ->
    list_to_binary(io_lib:format("~p", [Reason])).

translate_error(no_exists) -> table_does_not_exist;
translate_error({no_exists, _}) -> table_does_not_exist;
translate_error({already_exists, _}) -> table_already_exists;
translate_error(not_found) -> not_found;
translate_error({not_active, _}) -> not_started;
translate_error(Reason) ->
    {erlang_error, format_reason(Reason)}.

%% Remove the Mnesia directory (for test cleanup after schema operations).
cleanup_mnesia_dir() ->
    Dir = mnesia:system_info(directory),
    case filelib:is_dir(Dir) of
        true ->
            {ok, Files} = file:list_dir(Dir),
            lists:foreach(
                fun(F) -> file:delete(filename:join(Dir, F)) end,
                Files
            ),
            file:del_dir(Dir),
            {ok, nil};
        false ->
            {ok, nil}
    end.
