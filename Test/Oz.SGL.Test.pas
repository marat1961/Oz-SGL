// Standard Generic Library (SGL) for Pascal
// Copyright (c) 2020, 2026 Marat Shaimardanov
// SPDX-License-Identifier: Apache-2.0

unit Oz.SGL.Test;

interface

uses
  System.SysUtils, System.UITypes, System.Classes, System.Math,
  System.Generics.Defaults, System.Diagnostics, TestFramework,
  Oz.SGL.HandleManager, Oz.SGL.Heap, Oz.SGL.Hash, Oz.SGL.Collections;

{$T+}

const
  ItemsCount = 3000;
  LengthEps = 1e-6;

type

{$Region 'TTestRecord'}

  t3 = record
    a, b, c: Byte;
  end;

  t7 = array [0..6] of Byte;

  TId = record
    v: Integer;
  end;

  PEntry = ^TEntry;
  TEntry = record
    tag: Integer;
    h: TId;
  end;

  PTestRecord = ^TTestRecord;
  TTestRecord = record
  strict private class var
    Meta: PsgItemMeta;
  public var
    e: TEntry;
    v: Integer;
    s: string;
    class function GetMeta: PPsgItemMeta; static;
    procedure Init(v, id: Integer);
    function Equals(const r: TTestRecord): Boolean;
  end;

{$EndRegion}

{$Region 'TModelArenaTest'}

  TModelArenaTest = class(TTestCase)
  public
    meta: TsgItemMeta;
    TempPool, ModelPool: TSegmentPool;
    TempArena, ModelArena: TArena;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestTempResetKeepsModel;
    procedure TestValueCopy;
  end;

{$EndRegion}

{$Region 'TArenaTest'}

  TArenaTest = class(TTestCase)
  public
    meta: TsgItemMeta;
    Pool: TSegmentPool;
    Arena: TArena;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAllocRun;
    procedure TestPointerStableAcrossRuns;
    procedure TestResetManaged;
    procedure TestPoolReuse;
    procedure TestResetCallsOnFree;
    procedure TestResetAfterMetaScope;
  end;

{$EndRegion}

{$Region 'TPerson'}

  PPerson = ^TPerson;
  TPerson = record
  var
    id: Integer;
    name: string;
  strict private class var
    Meta: PsgItemMeta;
    Meta1: PsgItemMeta;
  public
    class function GetMeta: PPsgItemMeta; static;
    class function GetMeta1: PPsgItemMeta; static;
    class function GenName(d: Integer): string; static;
    constructor From(const name: string);
    procedure Clear;
  end;

{$EndRegion}

{$Region 'TVector'}

  PVector = ^TVector;
  TVector = record
    x, y, z: Double;
    constructor From(x, y, z: Double);
    function Plus(const v: TVector): TVector;
    function Minus(const v: TVector): TVector;
    function Equals(const v: TVector; tol: Double = LengthEps): Boolean;
    function MagSquared: Double;
    function Hash: NativeInt;
  end;

{$EndRegion}

{$Region 'TMyInterface'}

  IIntId = interface
    procedure SetId(const id: Integer);
    function GetId: Integer;
    property Id: Integer read GetId write SetId;
  end;

  TIntId = class(TInterfacedObject, IIntId)
  private
    FId: Integer;
  public
    destructor Destroy; override;
    procedure SetId(const id: Integer);
    function GetId: Integer;
    property Id: Integer read GetId write SetId;
  end;

{$EndRegion}

{$Region 'TsgHandleManagerTest'}

  TsgHandleManagerTest = class(TTestCase)
  private
    Visited, Count: Integer;
    procedure Visit(h: hCollection);
  public
    region: hRegion;
    hm: TsgHandleManager;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestSimpleExample;
    procedure TestNode;
    procedure TestInvalidHandle;
    procedure TestCorrectPointer;
    procedure TestTwoPointers;
    procedure TestUpdateInvalidHandle;
    procedure TestUpdateExistingHandle;
    procedure TestPointerRemoved;
    procedure TestRemoveNonExist;
    procedure TestTooManyItemsAdded;
    procedure TestManyItemsAddedRemoveAdd;
    procedure TestSameSlotIsDifferent;
    procedure TestDeleteSameSlot;
    procedure TestDeleteDeletingSameSlot;
    procedure TestTraversal;
  end;

{$EndRegion}

{$Region 'TsgMemoryManagerTest'}

  TsgMemoryManagerTest = class(TTestCase)
  const
    N = 200;
  public
    mem: array [0 .. N - 1] of TsgFreeBlock;
    guard: Integer;
    mm: TsgMemoryManager;
    TotalSize: Cardinal;
    StartHeap: PsgFreeBlock;
    p1, p2, p3, p4, p5, p6: Pointer;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure CheckLast(p: PsgFreeBlock);
    procedure CheckFreeList;
  published
    procedure TestAlloc;
    procedure TestAllocSmall;
    procedure TestInvalidSize;
    procedure TestDefragment;
    procedure TestDefragmentTop;
    procedure TestFreeWithTop;
    procedure TestFreeWithBottom;
    procedure TestFreeWithBoth;
    procedure TestCoalesceAll;
    procedure TestInvalidParameter;
    procedure TestRealloc;
    procedure TestRealloc2;
    procedure TestReallocInvalid;
  end;

{$EndRegion}

{$Region 'TSysCtxTest'}

  TSysCtxTest = class(TTestCase)
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCreateMeta;
    procedure TestCreateTeMeta;
  end;

{$EndRegion}

{$Region 'TUnbrokenRegionTest'}

  TUnbrokenRegionTest = class(TTestCase)
  type
    TUpdateProc = procedure(p: Pointer; value: Integer);
    TParam<T> = record
    var
      a, b, c: T;
      update: TUpdateProc;
      equals: TEqualsFunc;
      procedure Init(av, bv: T; u: TUpdateProc; eq: TEqualsFunc);
    end;
  public
    meta: PsgItemMeta;
    region: TUnbrokenRegion;
    item: TsgItem;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure Init<T>(var value: T);
    function Add<T>(const value: T): Integer;
    procedure Get<T>(idx: Integer; var value: T);
    procedure _CRUD<T>(var a, b: T; equals: TEqualsFunc);
    procedure _Clear<T>(var prm: TParam<T>);
    procedure _AssignItems<T>;
    procedure _FreeItems<T>;
    procedure _Checks<T>;
    procedure _Test<T>(var prm: TParam<T>);
  published
    procedure Test;
    procedure _Byte;
    procedure _Word;
    procedure _Integer;
    procedure _Int64;
    procedure _Size3;
    procedure _Size7;
    procedure _ManagedType;
    procedure _Variant;
    procedure _Object;
    procedure _Interface;
    procedure _DynArray;
    procedure _String;
    procedure _WideString;
    procedure _RawByteString;
    procedure TestGetItemsSingleRunOnly;
  end;

{$EndRegion}

{$Region 'TSegmentedRegionTest'}

  TSegmentedRegionTest = class(TTestCase)
  public
    region: TSegmentedRegion;
    meta: PsgItemMeta;
    item: TsgItem;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure Init<T>(var value: T);
  published
    procedure TestPointerStableAcrossGrowth;
  end;

{$EndRegion}

{$Region 'TsgItemTest'}

  TsgItemTest = class(TTestCase)
  public
    region: TMemoryRegion;
    meta: PsgItemMeta;
    item: TsgItem;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure InitItem<T>(var value: T);
  published
    procedure TestByte;
    procedure TestChar;
    procedure TestWord;
    procedure Test4;
    procedure Test8;
    procedure Test0;
    procedure TestOtherSize;
    procedure TestItem;
    procedure TestManaged;
    procedure TestVariant;
    procedure TestObject;
    procedure TestInterface;
    procedure TestWeakRef;
    procedure TestDynArray;
    procedure TestString;
    procedure TestWideString;
    procedure TestRawByteString;
  end;

{$EndRegion}

{$Region 'THeapPoolTest'}

  PListNode = ^TListNode;
  TListNode = record
    next: PListNode;
    n: Integer;
  end;

  THeapPoolTest = class(TTestCase)
  public
    HeapPool: THeapPool;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure _MemSegment;
    procedure _hMeta;
    procedure _CreateRegion;
    procedure _CreateUnbrokenRegion;
  end;

{$EndRegion}

{$Region 'TestTSharedRegion'}

  TestTSharedRegion = class(TTestCase)
  private
    Descr: TMemoryDescriptor;
    a, b, c, d, e: PTestRecord;
  public
    Meta: PsgItemMeta;
    Region: TSharedRegion;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAlloc;
    procedure TestFreeMem;
    procedure TestRealloc;
  end;

{$EndRegion}

{$Region 'TestTsgArray'}

  TestTsgArray = class(TTestCase)
  public
    Meta: PsgItemMeta;
    Region: TSharedRegion;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestSetCount;
    procedure TestAdd;
    procedure TestDelete;
    procedure TestInsert;
    procedure TestAppendAndIndexAcrossRuns;
  end;

{$EndRegion}

{$Region 'TsgTupleMetaTest'}

  TsgTupleMetaTest = class(TTestCase)
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure _TupleOffset;
    procedure _MakePair;
    procedure _MakeTrio;
    procedure _MakeQuad;
    procedure _Cat;
    procedure _Add;
    procedure _Insert;
  end;

{$EndRegion}

{$Region 'TsgTupleTest'}

  TsgTupleTest = class(TTestCase)
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure _TupleOffset;
    procedure _Assign;
    procedure _AssignPart;
  end;

{$EndRegion}

{$Region 'TestTsgList'}

  TestTsgList = class(TTestCase)
  public
    List: TsgList<TTestRecord>;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAdd;
    procedure TestAdd1;
    procedure TestDelete;
    procedure TestInsert;
    procedure TestRemove;
    procedure TestExchange;
    procedure TestSort;
    procedure TestReverse;
    procedure TestAssign;
    procedure TestInsertAcrossRuns;
    procedure TestDeleteAcrossRuns;
    procedure TestSortAcrossRuns;
    procedure TestDeleteThenAdd;
    procedure TestListPropertyAcrossRuns;
  end;

{$EndRegion}

{$Region 'TsgRecordListTest'}

  TsgRecordListTest = class(TTestCase)
  public
    List: TsgRecordList<TTestRecord>;
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure _Add0;
    procedure _Add;
    procedure _Delete;
    procedure _Exchange;
    procedure _IndexOf;
    procedure _Sort;
    procedure _Reverse;
  end;

{$EndRegion}

{$Region 'TsgForwardListTest'}

  TsgForwardListTest = class(TTestCase)
  public
    List: TsgForwardList<TPerson>;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure DumpList;
  published
    procedure _Clear;
    procedure _Empty;
    procedure _Count;
    procedure _Front;
    procedure _PushFront;
    procedure _InsertAfter;
    procedure _PopFront;
    procedure _Reverse;
    procedure _Sort;
    procedure _Eol;
    procedure TestPointerStableAcrossGrowth;
  end;

{$EndRegion}

{$Region 'TSplayTreeTest'}

  TSplayTreeTest = class(TTestCase)
  type
    TDoubleNode = TSplayTree<Double>.TNode;
  public
    tree: TSplayTree<Double>;
    meta: TSplayTree<Double>.TSplayMeta;
    region: PSegmentedRegion;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure DumpList;
  published
    procedure _Insert;
    procedure _Insert2;
    procedure _MinMax;
    procedure _Find;
    procedure _FindStatic;
    procedure TestPointerStableAcrossGrowth;
  end;

{$EndRegion}

{$Region 'TsgLinkedListTest'}

  TsgLinkedListTest = class(TTestCase)
  public
    List: TsgLinkedList<TPerson>;
    procedure SetUp; override;
    procedure TearDown; override;
    procedure DumpList;
  published
    procedure _Clear;
    procedure _Empty;
    procedure _Count;
    procedure _Front;
    procedure _Back;
    procedure _PushFront;
    procedure _PushBack;
    procedure _Insert;
    procedure _PopFront;
    procedure _PopBack;
    procedure _Reverse;
    procedure _Sort;
    procedure _Eol;
    procedure _Bol;
  end;

{$EndRegion}

{$Region 'TsgHasherTest'}

  TsgHasherTest = class(TTestCase)
  published
    procedure TestByte;
    procedure TestWord;
    procedure TestInt32;
    procedure TestInt64;
    procedure TestString;
    procedure TestWString;
    procedure TestAnsiString;
    procedure TestShortString;
  end;

{$EndRegion}

{$Region 'TsgHashMapTest: Test methods for class TsgHashMap'}

type
  THashMapPair = TsgPair<TVector, Integer>;
  PHashMapPair = ^THashMapPair;
  TIter = TsgHashMapIterator<TVector, Integer>;

  THashMapValue = record
    e: TEntry;
    v: Integer;
  end;

  TsgHashMapTest = class(TTestCase)
  strict private
    Map: TsgHashMap<TVector, Integer>;
  public
    procedure SetUp; override;
    procedure TearDown; override;
    procedure GenPair(i: Integer; var pair: TsgPair<TVector, Integer>);
  published
    procedure TestTemporaryPair;
    procedure TestInsert;
    procedure TestInsertOrUpdate;
    procedure TestFind;
    procedure TestPairIterator;
    procedure TestKeyIterator;
    procedure TestValuesIterator;
    procedure TestMaximumId;
    procedure TestAddAndAssignId;
    procedure TestAssign;
  end;

{$EndRegion}

{$Region 'TsgMapTest'}

  // Test methods for class TsgMap
  TsgMapTest = class(TTestCase)
  type
    TMapPair = TsgPair<TPerson, Integer>;
    PMapPair = ^TMapPair;
  strict private
    FMap: TsgMap<TPerson, Integer>;
    nn: Integer;
    procedure CheckNode(p: TsgMapIterator<TPerson, Integer>.PNode);
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestFind;
    procedure TestIterator;
  end;

{$EndRegion}

{$Region 'TsgSetTest'}

  TsgSetTest = class(TTestCase)
  strict private
    FSet: TsgSet<TPerson>;
    snn: Integer;
    procedure CheckSetNode(p: TsgSetIterator<TPerson>.PNode);
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestFind;
    procedure TestIterator;
  end;

{$EndRegion}

{$Region 'TestTsgTaggedList'}

  TestTsgTaggedList = class(TTestCase)
  const
    ItemsCount = 4000;
  strict private
    FsdList: TsgTaggedList<TTestRecord>;
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAdd;
    procedure TestDelete;
    procedure TestInsert;
    procedure TestAddToBeginning;
    procedure TestClearTags;
    procedure TestRemoveTagged;
    procedure TestSort;
  end;

{$EndRegion}

{$Region 'TestTsgIdList'}

  TestTsgIdList = class(TTestCase)
  strict private
    FsdList: TsgIdList<TTestRecord>;
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAdd;
    procedure TestDelete;
    procedure TestFindById;
    procedure TestFindByIdNoOops;
    procedure TestRemoveById;
    procedure TestAssign;
  end;

{$EndRegion}

{$Region 'TestTsgIdMap'}

  TestTsgIdMap = class(TTestCase)
  strict private
    FMap: TsgIdMap<TTestRecord>;
    FExpected: array of Cardinal;
    FIndex: Integer;
    procedure CheckNode(p: TsgMapIterator<Cardinal, TTestRecord>.PNode);
  public
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAdd;
    procedure TestAddExisting;
    procedure TestPut;
    procedure TestItems;
    procedure TestClear;
    procedure TestOrder;
    procedure TestOnFree;
  end;

{$EndRegion}

function PersonIdCompare(a, b: Pointer): Integer;
function PersonCompare(a, b: Pointer): Integer;

implementation

function PersonIdCompare(a, b: Pointer): Integer;
type
  TIter = TsgLinkedList<TPerson>.TIterator;
begin
  Result := TIter(a).Value.id - TIter(b).Value.id;
end;

function PersonIdCompare1(a, b: Pointer): Integer;
type
  PItem = TsgForwardList<TPerson>.PItem;
var
  pa, pb: PItem;
begin
  pa := PItem(a);
  pb := PItem(b);
  Result := pa.Value.id - pb.Value.id;
end;

function PersonCompare(a, b: Pointer): Integer;
begin
  Result := CompareText(PPerson(a).name, PPerson(b).name);
end;

{$Region 'TTestRecord'}

class function TTestRecord.GetMeta: PPsgItemMeta;
begin
  if Meta = nil then
    Meta := SysCtx.CreateMeta<TTestRecord>(nil);
  Result := @Meta;
end;

procedure TTestRecord.Init(v, id: Integer);
begin
  e.tag := 0;
  e.h.v := id;
  Self.v := v;
end;

function TTestRecord.Equals(const r: TTestRecord): Boolean;
begin
  Result := (e.tag = r.e.tag) and (e.h.v = r.e.h.v) and (v = r.v) and (s = r.s);
end;

function TestRecordCompare(Left, Right: Pointer): Integer;
type
  PTestRecord = ^TTestRecord;
begin
  Result := PTestRecord(Left).v - PTestRecord(Right).v;
end;

{$EndRegion}

{$Region 'TPerson'}

procedure FreePerson(ptr: Pointer);
var
  it: TsgLinkedList<TPerson>.TIterator;
begin
  it := TsgLinkedList<TPerson>.TIterator(ptr);
  it.Value^ := Default(TPerson);
end;

procedure FreePerson1(ptr: Pointer);
var
  it: TsgForwardList<TPerson>.TIterator;
begin
  it := TsgForwardList<TPerson>.TIterator(ptr);
  it.Value^ := Default(TPerson);
end;

class function TPerson.GetMeta: PPsgItemMeta;
begin
  if Meta = nil then
    // The linked-list node has a 16-byte link header before the value.
    Meta := SysCtx.CreateMeta<TsgLinkedList<TPerson>.TItem>(FreePerson);
  Result := @Meta;
end;

class function TPerson.GetMeta1: PPsgItemMeta;
begin
  if Meta1 = nil then
    Meta1 := SysCtx.CreateMeta<TTestRecord>(FreePerson1);
  Result := @Meta1;
end;

constructor TPerson.From(const name: string);
begin
  Self.id := 0;
  Self.name := name;
end;

procedure TPerson.Clear;
begin
  Self := Default(TPerson);
end;

class function TPerson.GenName(d: Integer): string;
var
  n, c: Integer;
  ch: Char;
begin
  n := 5;
  Result := '';
  repeat
    c := d mod 10;
    d := d div 10;
    ch := Char(c + Ord('0'));
    Result := ch + Result;
    if n > 0 then Dec(n);
  until d = 0;
  while n > 0 do
  begin
    Result := '0' + Result;
    Dec(n);
  end;
  Result := 'P' + Result;
end;

{$EndRegion}

{$Region 'TsgHandleManagerTest'}

procedure TsgHandleManagerTest.SetUp;
begin
  inherited;
  region.v := 5;
  hm.Init(region);
end;

procedure TsgHandleManagerTest.TearDown;
begin
  inherited;
end;


procedure TsgHandleManagerTest.TestSimpleExample;
var
  size: Integer;
begin
  size := sizeof(TsgHandleManager.TNode);
  CheckTrue(size = sizeof(Pointer) + 6);
end;

procedure TsgHandleManagerTest.TestNode;
var
  n: TsgHandleManager.TNode;
  i: Integer;
begin
  n.Init(7, 5);
  CheckTrue(n.next = 7);
  CheckTrue(n.prev = 5);
  CheckTrue(n.counter = 1);
  CheckTrue(n.active = False);
  n.active := True;
  CheckTrue(n.active = True);
  CheckTrue(n.next = 7);
  CheckTrue(n.prev = 5);
  CheckTrue(n.counter = 1);
  n.active := False;
  CheckTrue(n.active = False);
  for i := 0 to 127 do
  begin
    n.counter := i;
    CheckTrue(n.next = 7);
    CheckTrue(n.prev = 5);
    CheckTrue(n.counter = i);
    CheckTrue(n.active = False);
  end;
  n.counter := 127;
  for i := 0 to TsgHandleManager.MaxNodes - 1 do
  begin
    n.next := i;
    CheckTrue(n.next = i);
    CheckTrue(n.prev = 5);
    CheckTrue(n.counter = 127);
    CheckTrue(n.active = False);
  end;
  for i := 0 to TsgHandleManager.MaxNodes - 1 do
  begin
    n.prev := i;
    CheckTrue(n.next = TsgHandleManager.MaxNodes - 1);
    CheckTrue(n.prev = i);
    CheckTrue(n.counter = 127);
    CheckTrue(n.active = False);
  end;
end;

procedure TsgHandleManagerTest.TestInvalidHandle;
var
  h: hCollection;
  p: Pointer;
begin
  CheckTrue(hm.Count = 0);
  h := hCollection.From(123, 4, region);
  p := hm.Get(h);
  CheckTrue(p = nil);
end;

procedure TsgHandleManagerTest.TestCorrectPointer;
var
  h: hCollection;
  p, r: Pointer;
begin
  p := Pointer(12783);
  h := hm.Add(p);
  r := hm.Get(h);
  CheckTrue(p = r);
end;

procedure TsgHandleManagerTest.TestTwoPointers;
var
  h0, h1: hCollection;
  p0, p1, r: Pointer;
begin
  p0 := Pointer(456);
  p1 := Pointer(12783);
  h0 := hm.Add(p0);
  h1 := hm.Add(p1);
  r := hm.Get(h0);
  CheckTrue(p0 = r);
  r := hm.Get(h1);
  CheckTrue(p1 = r);
end;

procedure TsgHandleManagerTest.TestUpdateInvalidHandle;
var
  h, h1: hCollection;
  a, b: Pointer;
  ok: Boolean;
begin
  a := Pointer(3);
  h := hm.Add(a);
  h1 := hCollection.From(h.index + 1, 0, region);
  ok := False;
  try
    b := Pointer(4);
    hm.Update(h1, b);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgHandleManagerTest.TestUpdateExistingHandle;
var
  h: hCollection;
  a, b, r: Pointer;
begin
  a := Pointer(456);
  b := Pointer(12783);
  h := hm.Add(a);
  hm.Update(h, b);
  r := hm.Get(h);
  CheckTrue(r <> nil);
  CheckTrue(r = b);
end;

procedure TsgHandleManagerTest.TestPointerRemoved;
var
  h0, h1: hCollection;
  p0, p1, r: Pointer;
begin
  p0 := Pointer(456);
  p1 := Pointer(12783);
  h0 := hm.Add(p0);
  h1 := hm.Add(p1);
  hm.Remove(h0);
  r := hm.Get(h0);
  CheckTrue(r = nil);
  r := hm.Get(h1);
  CheckTrue(p1 = r);
end;

procedure TsgHandleManagerTest.TestRemoveNonExist;
var
  h, hne: hCollection;
  p: Pointer;
  ok: Boolean;
begin
  p := Pointer(456);
  h := hm.Add(p);
  hne := hCollection.From(747, 6, region);
  ok := False;
  try
    hm.Remove(hne);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgHandleManagerTest.TestTooManyItemsAdded;
var
  h: hCollection;
  p: Pointer;
  i: Integer;
  ok: Boolean;
begin
  p := Pointer(4526);
  for i := 0 to hm.MaxNodes - 3 do
    h := hm.Add(p);
  ok := False;
  try
    hm.Add(p);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgHandleManagerTest.TestManyItemsAddedRemoveAdd;
var
  h: hCollection;
  p: Pointer;
  i: Integer;
begin
  p := Pointer(4526);
  for i := 0 to hm.MaxNodes - 3 do
    h := hm.Add(p);
  hm.Remove(h);
  h := hm.Add(p);
  CheckTrue(h.v <> 0);
end;

procedure TsgHandleManagerTest.TestSameSlotIsDifferent;
var
  h, nh: hCollection;
  p: Pointer;
  i: Integer;
begin
  p := Pointer(4526);
  for i := 0 to hm.MaxNodes - 3 do
    h := hm.Add(p);
  hm.Remove(h);
  nh := hm.Add(p);
  CheckTrue(h.Index = nh.Index);
  CheckTrue(h.counter <> nh.counter);
end;

procedure TsgHandleManagerTest.TestDeleteSameSlot;
var
  h: hCollection;
  p, r: Pointer;
  i: Integer;
begin
  p := Pointer(4526);
  h := hm.Add(p);
  for i := 0 to hm.MaxNodes - 4 do
    hm.Add(p);
  hm.Remove(h);
  hm.Add(p);
  r := hm.Get(h);
  CheckTrue(r = nil);
end;

procedure TsgHandleManagerTest.TestDeleteDeletingSameSlot;
var
  h: hCollection;
  p: Pointer;
  i: Integer;
  ok: Boolean;
begin
  p := Pointer(4526);
  h := hm.Add(p);
  for i := 0 to hm.MaxNodes - 4 do
    hm.Add(p);
  hm.Remove(h);
  hm.Add(p);
  ok := False;
  try
    hm.Remove(h);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgHandleManagerTest.Visit(h: hCollection);
var
  i: Integer;
  p: Pointer;
begin
  Inc(Self.Visited);
  p := hm.Get(h);
  i := Integer(p);
  Inc(Self.Count, i);
end;

procedure TsgHandleManagerTest.TestTraversal;
var
  p: Pointer;
  i: Integer;
begin
  Self.Visited := 0;
  Self.Count := 0;
  i := 0;
  while hm.Count < hm.GuardNode - 1 do
  begin
    p := Pointer(hm.Count);
    hm.Add(p);
    Inc(i);
    CheckTrue(i = hm.Count);
  end;
  hm.Traversal(Visit);
end;

{$EndRegion}

{$Region 'TsgMemoryManagerTest'}

procedure TsgMemoryManagerTest.SetUp;
begin
  inherited;
  guard := 12345;
  TotalSize := sizeof(TsgFreeBlock) * N;
  StartHeap := @mem[0];
  mm.Init(StartHeap, TotalSize);
  Assert(guard = 12345);
end;

procedure TsgMemoryManagerTest.TearDown;
begin
  inherited;
  CheckTrue(guard = 12345);
end;

procedure TsgMemoryManagerTest.CheckFreeList;
var
  p: PsgFreeBlock;
  prevEnd: NativeUInt;
begin
  prevEnd := 0;
  p := mm.Avail;
  while p <> nil do
  begin
    CheckTrue(p.Size >= TsgMemoryManager.MinSize);
    CheckTrue((NativeUInt(p) and 3) = 0);
    CheckTrue(NativeUInt(p) >= NativeUInt(StartHeap));
    CheckTrue(NativeUInt(p) + p.Size <= NativeUInt(mm.TopMemory));
    if prevEnd <> 0 then
      CheckTrue(NativeUInt(p) >= prevEnd);
    prevEnd := NativeUInt(p) + p.Size;
    p := p.Next;
  end;
end;

procedure TsgMemoryManagerTest.TestAlloc;
var
  off: NativeUInt;
begin
  off := 0;
  p1 := mm.Alloc(8);
  CheckTrue(p1 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(8));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);

  p2 := mm.Alloc(32);
  CheckTrue(p2 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(32));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);

  p3 := mm.Alloc(40);
  CheckTrue(p3 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(40));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);

  p4 := mm.Alloc(16);
  CheckTrue(p4 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(16));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);

  p5 := mm.Alloc(256);
  CheckTrue(p5 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(256));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);

  p6 := mm.Alloc(64);
  CheckTrue(p6 = PsgFreeBlock(PByte(StartHeap) + off));
  Inc(off, mm.BlockSize(64));
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + off));
  CheckTrue(mm.Avail.Next = nil);
  CheckTrue(mm.Avail.Size = TotalSize - off);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestAllocSmall;
var
  i: Integer;
begin
  p1 := mm.Alloc(8);
  p2 := mm.Alloc(8);
  CheckTrue(p1 <> nil);
  CheckTrue(p2 <> nil);
  CheckTrue(mm.BlockSize(8) >= TsgMemoryManager.MinSize);
  for i := 0 to 7 do
    PByte(p2)[i] := $A0 + i;
  mm.Dealloc(p1, 8);
  for i := 0 to 7 do
    CheckTrue(PByte(p2)[i] = $A0 + i);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestInvalidSize;
var
  ok: Boolean;
begin
  ok := False;
  try
    mm.Alloc(0);
  except
    ok := True;
  end;
  CheckTrue(ok);

  p1 := mm.Alloc(16);
  ok := False;
  try
    mm.Dealloc(p1, 0);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgMemoryManagerTest.TestDefragmentTop;
var
  top: PsgFreeBlock;
begin
  TestAlloc;
  top := mm.Avail;
  CheckTrue(mm.Avail = top);

  mm.Dealloc(p6, 64); // p6 is adjacent to the top block from below
  CheckTrue(mm.Avail = p6);
  CheckTrue(mm.Avail.Next = nil);
  CheckLast(mm.Avail);
  CheckTrue(NativeUInt(mm.Avail) + mm.Avail.Size = NativeUInt(mm.TopMemory));
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestDefragment;
var
  p, top: PsgFreeBlock;
begin
  TestAlloc;
  top := mm.Avail;
  mm.Dealloc(p1, 8);
  mm.Dealloc(p3, 40);
  mm.Dealloc(p5, 256);

  p := mm.Avail;
  CheckTrue(p = p1);
  CheckTrue(p.Size = mm.BlockSize(8));
  p := p.Next;
  CheckTrue(p = p3);
  CheckTrue(p.Size = mm.BlockSize(40));
  p := p.Next;
  CheckTrue(p = p5);
  CheckTrue(p.Size = mm.BlockSize(256));
  p := p.Next;
  CheckTrue(p = top);
  CheckLast(p);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.CheckLast(p: PsgFreeBlock);
begin
  var rest := PByte(mm.TopMemory) - PByte(p);
  CheckTrue(p.Size = rest);
  CheckTrue(p.Next = nil);
end;

procedure TsgMemoryManagerTest.TestFreeWithTop;
var
  top: PsgFreeBlock;
begin
  TestAlloc;
  top := mm.Avail;
  mm.Dealloc(p2, 32);
  CheckTrue(mm.Avail = p2);
  CheckTrue(PsgFreeBlock(p2).Size = mm.BlockSize(32));
  CheckTrue(PsgFreeBlock(p2).Next = top);

  mm.Dealloc(p1, 8);
  CheckTrue(mm.Avail = p1);
  CheckTrue(PsgFreeBlock(p1).Size = mm.BlockSize(8) + mm.BlockSize(32));
  CheckTrue(PsgFreeBlock(p1).Next = top);
  CheckLast(top);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestFreeWithBottom;
var
  top: PsgFreeBlock;
begin
  TestAlloc;
  top := mm.Avail;
  mm.Dealloc(p2, 32);
  CheckTrue(mm.Avail = p2);
  CheckTrue(PsgFreeBlock(p2).Size = mm.BlockSize(32));
  CheckTrue(PsgFreeBlock(p2).Next = top);

  mm.Dealloc(p3, 40); // p3 is adjacent to p2 from above
  CheckTrue(mm.Avail = p2);
  CheckTrue(PsgFreeBlock(p2).Size = mm.BlockSize(32) + mm.BlockSize(40));
  CheckTrue(PsgFreeBlock(p2).Next = top);
  CheckLast(top);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestFreeWithBoth;
var
  top: PsgFreeBlock;
begin
  TestAlloc;
  top := mm.Avail;

  mm.Dealloc(p1, 8);
  CheckTrue(mm.Avail = p1);
  CheckTrue(PsgFreeBlock(p1).Size = mm.BlockSize(8));

  mm.Dealloc(p3, 40);
  CheckTrue(mm.Avail = p1);
  CheckTrue(PsgFreeBlock(p1).Next = PsgFreeBlock(p3));
  CheckTrue(PsgFreeBlock(p3).Size = mm.BlockSize(40));

  mm.Dealloc(p2, 32);
  CheckTrue(mm.Avail = p1);
  CheckTrue(PsgFreeBlock(p1).Size = mm.BlockSize(8) + mm.BlockSize(32) + mm.BlockSize(40));
  CheckTrue(PsgFreeBlock(p1).Next = top);
  CheckLast(top);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestCoalesceAll;
begin
  TestAlloc;
  mm.Dealloc(p4, 16);
  mm.Dealloc(p2, 32);
  mm.Dealloc(p6, 64);
  mm.Dealloc(p1, 8);
  mm.Dealloc(p5, 256);
  mm.Dealloc(p3, 40);
  CheckTrue(mm.Avail = StartHeap);
  CheckTrue(mm.Avail.Size = TotalSize);
  CheckTrue(mm.Avail.Next = nil);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestInvalidParameter;
var
  ok: Boolean;
begin
  TestAlloc;
  ok := False;
  try
    mm.Dealloc(nil, 8);
  except
    ok := True;
  end;
  CheckTrue(ok);
  ok := False;
  try
    mm.Dealloc(@ok, 8);
  except
    ok := True;
  end;
  CheckTrue(ok);
  mm.Dealloc(p1, 8);
// If we try to return the same block of memory again, the program loops!
// mm.Dealloc(p1, 8);
end;

procedure TsgMemoryManagerTest.TestRealloc;
var
  p, top: PsgFreeBlock;
  pb: PByte;
  i: Integer;
begin
  p1 := mm.Alloc(8);
  CheckTrue(p1 = StartHeap);
  top := mm.Avail;
  CheckTrue(top = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(8)));
  CheckTrue(top.Size = TotalSize - mm.BlockSize(8));
  CheckTrue(top.Next = nil);

  pb := p1;
  for i := 1 to 8 do
  begin
    pb^ := i;
    Inc(pb);
  end;
  p2 := mm.Realloc(p1, 8, 40);
  CheckTrue(p2 = p1);
  pb := p2;
  for i := 1 to 8 do
  begin
    CheckTrue(pb^ = i);
    Inc(pb);
  end;
  for i := 9 to 40 do
  begin
    CheckTrue(pb^ = 0);
    Inc(pb);
  end;
  p := mm.Avail;
  CheckTrue(p = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(40)));
  CheckTrue(p.Size = TotalSize - mm.BlockSize(40));
  CheckTrue(p.Next = nil);
  CheckFreeList;

  p3 := mm.Alloc(8);
  CheckTrue(p3 = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(40)));
  p := mm.Avail;
  CheckTrue(p = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(40) + mm.BlockSize(8)));
  CheckTrue(p.Size = TotalSize - mm.BlockSize(40) - mm.BlockSize(8));
  CheckTrue(p.Next = nil);

  mm.Dealloc(p2, 40);
  CheckTrue(mm.Avail = p2);
  CheckTrue(PsgFreeBlock(p2).Size = mm.BlockSize(40));
  CheckTrue(PsgFreeBlock(p2).Next = p);
  CheckLast(p);
  CheckFreeList;

  p4 := mm.Alloc(8);
  CheckTrue(p4 = p2);
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(8)));
  CheckTrue(mm.Avail.Size = mm.BlockSize(40) - mm.BlockSize(8));
  CheckTrue(mm.Avail.Next = p);
  CheckFreeList;

  pb := p4;
  for i := 1 to 8 do
  begin
    pb^ := i;
    Inc(pb);
  end;
  p5 := mm.Realloc(p4, 8, 24);
  CheckTrue(p5 = p4);
  pb := p5;
  for i := 1 to 8 do
  begin
    CheckTrue(pb^ = i);
    Inc(pb);
  end;
  for i := 9 to 24 do
  begin
    CheckTrue(pb^ = 0);
    Inc(pb);
  end;
  p := mm.Avail;
  CheckTrue(p = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(24)));
  CheckTrue(p.Size = mm.BlockSize(40) - mm.BlockSize(24));
  CheckTrue(p.Next = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(40) + mm.BlockSize(8)));
  CheckFreeList;

  // To avoid leaks, you must always return
  // the same amount of memory that was reserved.
  pb := p5;
  for i := 1 to 24 do
  begin
    pb^ := i;
    Inc(pb);
  end;
  p6 := mm.Realloc(p5, 24, 40);
  CheckTrue(p6 = p5);
  pb := p6;
  for i := 1 to 24 do
  begin
    CheckTrue(pb^ = i);
    Inc(pb);
  end;
  for i := 25 to 40 do
  begin
    CheckTrue(pb^ = 0);
    Inc(pb);
  end;
  CheckTrue(mm.Avail = PsgFreeBlock(PByte(StartHeap) + mm.BlockSize(40) + mm.BlockSize(8)));
  CheckTrue(mm.Avail.Size = TotalSize - mm.BlockSize(40) - mm.BlockSize(8));
  CheckTrue(mm.Avail.Next = nil);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestRealloc2;
var
  p, top, p7, p8: PsgFreeBlock;
  topSize: NativeUInt;
  pb: PByte;
  i: Integer;
begin
  TestAlloc;
  top := mm.Avail;
  topSize := top.Size; // the header is overwritten once the block is allocated

  mm.Dealloc(p1, 8);
  mm.Dealloc(p3, 40);
  CheckTrue(mm.Avail = p1);
  CheckTrue(PsgFreeBlock(p1).Size = mm.BlockSize(8));
  CheckTrue(PsgFreeBlock(p1).Next = PsgFreeBlock(p3));
  CheckTrue(PsgFreeBlock(p3).Size = mm.BlockSize(40));
  CheckTrue(PsgFreeBlock(p3).Next = top);
  CheckFreeList;

  pb := p4;
  for i := 1 to 16 do
  begin
    pb^ := i;
    Inc(pb);
  end;
  p7 := mm.Realloc(p4, 16, 64);
  CheckTrue(p7 = top); // no room in place: the block is moved to the top
  pb := PByte(p7);
  for i := 1 to 16 do
  begin
    CheckTrue(pb^ = i);
    Inc(pb);
  end;
  for i := 17 to 64 do
  begin
    CheckTrue(pb^ = 0);
    Inc(pb);
  end;
  p := mm.Avail;
  CheckTrue(p = p1);
  CheckTrue(p.Size = mm.BlockSize(8));
  p := p.Next;
  CheckTrue(p = p3);
  CheckTrue(p.Size = mm.BlockSize(40) + mm.BlockSize(16)); // p4 was freed below p3
  p := p.Next;
  CheckTrue(p = PsgFreeBlock(PByte(top) + mm.BlockSize(64)));
  CheckTrue(p.Size = topSize - mm.BlockSize(64));
  CheckTrue(p.Next = nil);
  CheckLast(p);
  CheckFreeList;

  pb := p2;
  for i := 1 to 32 do
  begin
    pb^ := i;
    Inc(pb);
  end;
  p8 := mm.Realloc(p2, 32, 128);
  CheckTrue(p8 = PsgFreeBlock(PByte(top) + mm.BlockSize(64)));
  pb := PByte(p8);
  for i := 1 to 32 do
  begin
    CheckTrue(pb^ = i);
    Inc(pb);
  end;
  for i := 33 to 128 do
  begin
    CheckTrue(pb^ = 0);
    Inc(pb);
  end;
  p := mm.Avail;
  CheckTrue(p = p1);
  CheckTrue(p.Size = mm.BlockSize(8) + mm.BlockSize(32) + mm.BlockSize(40) + mm.BlockSize(16));
  p := p.Next;
  CheckTrue(p = PsgFreeBlock(PByte(top) + mm.BlockSize(64) + mm.BlockSize(128)));
  CheckTrue(p.Size = topSize - mm.BlockSize(64) - mm.BlockSize(128));
  CheckTrue(p.Next = nil);
  CheckLast(p);
  CheckFreeList;
end;

procedure TsgMemoryManagerTest.TestReallocInvalid;
var
  ok: Boolean;
begin
  p1 := mm.Alloc(16);
  ok := False;
  try
    mm.Realloc(p1, 16, 0);
  except
    ok := True;
  end;
  CheckTrue(ok);

  ok := False;
  try
    mm.Realloc(p1, 16, 16); // not a growth
  except
    ok := True;
  end;
  CheckTrue(ok);

  ok := False;
  try
    mm.Realloc(p1, 16, 8); // shrink
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

{$EndRegion}

{$Region 'TSysCtxTest'}

procedure TSysCtxTest.SetUp;
begin
end;

procedure TSysCtxTest.TearDown;
begin
end;

procedure TSysCtxTest.TestCreateMeta;
var
  value: Integer;
  meta: PsgItemMeta;
  region: TUnbrokenRegion;
  item: TsgItem;
begin
  value := 45;
  meta := SysCtx.CreateMeta<Integer>;
  region.Init(meta, 1024);
  item.Init(region.Region^, value);
end;

procedure TSysCtxTest.TestCreateTeMeta;
var
  i: Integer;
  List: TsgTupleMeta.TsgTeMetaList;
  a, b, c, d, meta: PsgTupleElementMeta;
begin
  SysCtx.CreateTeMetas(4, List);
  a := List.Add;
  a.Offset := 0;
  b := List.Add;
  a.Offset := 4;
  c := List.Add;
  a.Offset := 8;
  d := List.Add;
  a.Offset := 16;
  for i := 0 to 3 do
  begin
    meta := List.Items[i];

  end;
end;

{$EndRegion}

{$Region 'TUnbrokenRegionTest'}

procedure TUnbrokenRegionTest.TParam<T>.Init(av, bv: T;
  u: TUpdateProc; eq: TEqualsFunc);
begin
  a := av;
  b := bv;
  update := u;
  equals := eq;
end;

procedure TUnbrokenRegionTest.SetUp;
begin
end;

procedure TUnbrokenRegionTest.TearDown;
begin
  region.Free;
end;

procedure TUnbrokenRegionTest.Init<T>(var value: T);
begin
  meta := SysCtx.CreateMeta<T>;
  region.Init(meta, 1024);
  item.Init(region.Region^, value);
end;

procedure TUnbrokenRegionTest.Get<T>(idx: Integer; var value: T);
type
  PT = ^T;
var
  p: Pointer;
begin
  // read
  p := region.GetItemPtr(idx);
  value := PT(p)^;
end;

function TUnbrokenRegionTest.Add<T>(const value: T): Integer;
type
  PT = ^T;
var
  idx: Integer;
  r: Pointer;
begin
  // create
  idx := region.Count;
  region.AddItem;
  // read
  r := region.GetItemPtr(idx);
  // update
  PT(r)^ := value;
  Result := idx;
end;

procedure TUnbrokenRegionTest._CRUD<T>(var a, b: T; equals: TEqualsFunc);
type
  TMyArray = array [0..100000] of T;
  PMyArray = ^TMyArray;
var
  c: T;
  idx: Integer;
begin
  Init<T>(a);
  item.Assign(b);
  CheckTrue(equals(@a, @b));
  idx := Add<T>(a);
  Get<T>(idx, b);
  CheckTrue(equals(@a, @b));
  c := PMyArray(region.GetItemPtr(0))[idx];
  CheckTrue(equals(@a, @c));
end;

procedure TUnbrokenRegionTest._Clear<T>(var prm: TParam<T>);
var
  i, idx: Integer;
begin
  CheckTrue(region.Count = 1);
  region.Clear;
  for i := 0 to 0 do
  begin
    prm.update(@prm.a, i);
    idx := Add<T>(prm.a);
    Get<T>(idx, prm.b);
    CheckTrue(prm.equals(@prm.a, @prm.b));
  end;
  CheckTrue(region.Count = 1);
end;

procedure TUnbrokenRegionTest._AssignItems<T>;
begin

end;

procedure TUnbrokenRegionTest._Checks<T>;
begin

end;

procedure TUnbrokenRegionTest._FreeItems<T>;
begin

end;

procedure TUnbrokenRegionTest._Test<T>(var prm: TParam<T>);
begin
  _CRUD<T>(prm.a, prm.b, prm.equals);
  _Clear<T>(prm);
  region.Free;
end;

procedure ByteUpdate(p: Pointer; value: Integer);
type
  PT = ^Byte;
begin
  PT(p)^ := value;
end;

function ByteEquals(a, b: Pointer): Boolean;
type
  PT = ^Byte;
begin
  Result := PT(a)^ = PT(b)^;
end;

procedure TUnbrokenRegionTest._Byte;
var
  prm: TParam<Byte>;
begin
  prm.Init(5, 43, ByteUpdate, ByteEquals);
  _Test<Byte>(prm);
end;

procedure WordUpdate(p: Pointer; value: Integer);
type
  PT = ^Word;
begin
  PT(p)^ := value;
end;

function WordEquals(a, b: Pointer): Boolean;
type
  PT = ^Word;
begin
  Result := PT(a)^ = PT(b)^;
end;

procedure TUnbrokenRegionTest._Word;
var
  prm: TParam<Word>;
begin
  prm.Init(5, 43, WordUpdate, WordEquals);
  _Test<Word>(prm);
end;

procedure IntUpdate(p: Pointer; value: Integer);
type
  PT = ^Integer;
begin
  PT(p)^ := value;
end;

function IntEquals(a, b: Pointer): Boolean;
type
  PT = ^Integer;
begin
  Result := PT(a)^ = PT(b)^;
end;

procedure TUnbrokenRegionTest._Integer;
var
  prm: TParam<Integer>;
begin
  prm.Init(5, 43, IntUpdate, IntEquals);
  _Test<Integer>(prm);
end;

procedure Int64Update(p: Pointer; value: Integer);
type
  PT = ^Int64;
begin
  PT(p)^ := value;
end;

function Int64Equals(a, b: Pointer): Boolean;
type
  PT = ^Int64;
begin
  Result := PT(a)^ = PT(b)^;
end;

procedure TUnbrokenRegionTest._Int64;
var
  prm: TParam<Int64>;
begin
  prm.Init(5, 43, Int64Update, Int64Equals);
  _Test<Int64>(prm);
end;

procedure t3Update(p: Pointer; value: Integer);
type
  PT = ^t3;
begin
  with PT(p)^ do
  begin
    a := value + 5;
    b := value + 25;
    c := value;
  end;
end;

function t3Equals(a, b: Pointer): Boolean;
type
  PT = ^t3;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := (pa.a = pb.a) and (pa.b = pb.b) and (pa.c = pb.c);
end;

procedure TUnbrokenRegionTest._Size3;
var
  prm: TParam<t3>;
  a, b: t3;
begin
  a.a := 45; a.b := 49; a.c := 78;
  b.a := 5; b.b := 12; b.c := 3;
  prm.Init(a, b, t3Update, t3Equals);
  _Test<t3>(prm);
end;

procedure t7Update(p: Pointer; value: Integer);
type
  PT = ^t7;
var
  i: Integer;
  pv: PT;
begin
  pv := PT(p);
  for i := 0 to High(t7) do
    pv[i] := value + i;
end;

function t7Equals(a, b: Pointer): Boolean;
type
  PT = ^t7;
var
  pa, pb: PT;
  i: Integer;
begin
  pa := PT(a); pb := PT(b);
  for i := 0 to High(t7) do
    if pa[i] <>  pb[i] then exit(False);
  Result := True;
end;

procedure TUnbrokenRegionTest._Size7;
var
  prm: TParam<t7>;
  a, b: t7;
  i: Integer;
begin
  for i := 0 to High(t7) do
  begin
    a[i] := i + 5;
    b[i] := i + 77;
  end;
  prm.Init(a, b, t7Update, t7Equals);
  _Test<t7>(prm);
end;

procedure PersonUpdate(p: Pointer; value: Integer);
type
  PT = ^TPerson;
begin
  with PT(p)^ do
  begin
    id := value;
    name := IntToStr(value);
  end;
end;

function PersonEquals(a, b: Pointer): Boolean;
type
  PT = ^TPerson;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := (pa.id = pb.id) and (pa.name = pb.name);
end;

procedure TUnbrokenRegionTest._ManagedType;
var
  a, b: TPerson;
  prm: TParam<TPerson>;
begin
  a := TPerson.From('Peter');
  a.id := 1;
  b := TPerson.From('Nick');
  b.id := 43;
  prm.Init(a, b, PersonUpdate, PersonEquals);
  _Test<TPerson>(prm);
end;

procedure VariantUpdate(p: Pointer; value: Integer);
type
  PT = ^Variant;
begin
  PT(p)^ := IntToStr(value);
end;

function VariantEquals(a, b: Pointer): Boolean;
type
  PT = ^Variant;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa^ = pb^;
end;

procedure TUnbrokenRegionTest._Variant;
var
  a, b: Variant;
  prm: TParam<Variant>;
begin
  a := 'Peter';
  b := 12.45;
  prm.Init(a, b, VariantUpdate, VariantEquals);
  _Test<Variant>(prm);
end;

procedure ObjectUpdate(p: Pointer; value: Integer);
type
  PT = ^TIntId;
begin
  PT(p)^.Id := value;
end;

function ObjectEquals(a, b: Pointer): Boolean;
type
  PT = ^TIntId;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa.Id = pb.Id;
end;

procedure TUnbrokenRegionTest._Object;
var
  a, b: TIntId;
  prm: TParam<TIntId>;
begin
  a := TIntId.Create;
  a.Id := 75;
  b := TIntId.Create;
  b.Id := 43;
  prm.Init(a, b, ObjectUpdate, ObjectEquals);
  _Test<TIntId>(prm);
end;

procedure InterfaceUpdate(p: Pointer; value: Integer);
type
  PT = ^IIntId;
begin
  PT(p)^.Id := value;
end;

function InterfaceEquals(a, b: Pointer): Boolean;
type
  PT = ^IIntId;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa.Id = pb.Id;
end;

procedure TUnbrokenRegionTest._Interface;
var
  a, b: IIntId;
  prm: TParam<IIntId>;
begin
  a := TIntId.Create;
  a.Id := 75;
  b := TIntId.Create;
  b.Id := 43;
  prm.Init(a, b, InterfaceUpdate, InterfaceEquals);
  _Test<IIntId>(prm);
end;

type
  TDynArray = TArray<Integer>;

procedure DynArrayUpdate(p: Pointer; value: Integer);
type
  PT = ^TDynArray;
var
  i: Integer;
  pa: PT;
begin
  pa := PT(p);
  for i := 0 to High(pa^) do
    pa^[i] := value + i;
end;

function DynArrayEquals(a, b: Pointer): Boolean;
type
  PT = ^TDynArray;
var
  pa, pb: PT;
  i: Integer;
begin
  pa := PT(a); pb := PT(b);
  if Length(pa^) <> Length(pb^) then exit(False);
  for i := 0 to High(pa^) do
    if pa^[i] <> pb^[i] then exit(False);
  Result := True;
end;

procedure TUnbrokenRegionTest._DynArray;
var
  a, b: TDynArray;
  prm: TParam<TDynArray>;
begin
  a := [5, 75, 588];
  b := [43];
  prm.Init(a, b, DynArrayUpdate, DynArrayEquals);
  _Test<TDynArray>(prm);
end;

procedure StringUpdate(p: Pointer; value: Integer);
type
  PT = ^string;
begin
  PT(p)^ := IntToStr(value);
end;

function StringEquals(a, b: Pointer): Boolean;
type
  PT = ^string;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa^ = pb^;
end;

procedure TUnbrokenRegionTest._String;
var
  a, b: string;
  prm: TParam<string>;
begin
  a := 'string a';
  b := 'string b';
  prm.Init(a, b, StringUpdate, StringEquals);
  _Test<string>(prm);
end;

procedure TUnbrokenRegionTest.Test;
type
  TMyArray = array [0..100000] of string;
  PMyArray = ^TMyArray;
var
  a, b, c: string;
  idx: Integer;
begin
  Init<string>(a);
  idx := Add<string>(a);
  Get<string>(idx, b);
  CheckTrue(StringEquals(@a, @b));
  c := PMyArray(region.GetItemPtr(0))[idx];
  CheckTrue(StringEquals(@a, @c));
  CheckTrue(region.Count = 1);
  region.Clear;
  idx := Add<string>(a);
  CheckTrue(idx = 0);
  region.Free;
end;

procedure WideStringUpdate(p: Pointer; value: Integer);
type
  PT = ^WideString;
begin
  PT(p)^ := IntToStr(value);
end;

function WideStringEquals(a, b: Pointer): Boolean;
type
  PT = ^WideString;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa^ = pb^;
end;

procedure TUnbrokenRegionTest._WideString;
var
  a, b: WideString;
  prm: TParam<WideString>;
begin
  a := 'string a';
  b := 'string b';
  prm.Init(a, b, WideStringUpdate, WideStringEquals);
  _Test<WideString>(prm);
end;

procedure RawByteStringUpdate(p: Pointer; value: Integer);
type
  PT = ^RawByteString;
begin
  PT(p)^ := RawByteString(IntToStr(value));
end;

function RawByteStringEquals(a, b: Pointer): Boolean;
type
  PT = ^RawByteString;
var
  pa, pb: PT;
begin
  pa := PT(a); pb := PT(b);
  Result := pa^ = pb^;
end;

procedure TUnbrokenRegionTest._RawByteString;
var
  a, b: RawByteString;
  prm: TParam<RawByteString>;
begin
  a := 'string a';
  b := 'string b';
  prm.Init(a, b, RawByteStringUpdate, RawByteStringEquals);
  _Test<RawByteString>(prm);
end;

procedure TUnbrokenRegionTest.TestGetItemsSingleRunOnly;
var
  i: Integer;
  ok: Boolean;
begin
  meta := SysCtx.CreateMeta<Integer>;
  region.Init(meta, 8);
  CheckTrue(region.GetItems <> nil);
  for i := 0 to 300 do
    region.AddItem;
  ok := False;
  try
    region.GetItems;
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

{$EndRegion}

{$Region 'TSegmentedRegionTest'}

procedure TSegmentedRegionTest.SetUp;
begin

end;

procedure TSegmentedRegionTest.TearDown;
begin

end;

procedure TSegmentedRegionTest.Init<T>(var value: T);
begin
  meta := SysCtx.CreateMeta<T>;
  region.Init(meta, 1024);
  item.Init(region.Region^, value);
end;

procedure TSegmentedRegionTest.TestPointerStableAcrossGrowth;
var
  p, q: Pointer;
  i: Integer;
begin
  meta := SysCtx.CreateMeta<Integer>;
  region.Init(meta, 1024);
  p := region.AddItem;
  PInteger(p)^ := 42;
  for i := 1 to 600 do
  begin
    q := region.AddItem;
    PInteger(q)^ := i;
  end;
  CheckTrue(region.GetItemPtr(0) = p);
  CheckTrue(PInteger(region.GetItemPtr(0))^ = 42);
end;

{$EndRegion}

{$Region 'TsgItemTest'}

procedure TsgItemTest.SetUp;
begin
  inherited;
end;

procedure TsgItemTest.TearDown;
begin
  inherited;
end;

procedure TsgItemTest.InitItem<T>(var value: T);
begin
  meta := SysCtx.CreateMeta<T>;
  region.Init(meta, 1024);
  item.Init(region, value);
end;

procedure TsgItemTest.TestByte;
var
  a, b: Byte;
begin
  a := 5;
  b := 43;
  InitItem<Byte>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.TestChar;
var
  a, b: Char;
begin
  a := 'Q';
  b := 'F';
  InitItem<Char>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.TestWord;
var
  a, b: Word;
begin
  a := 5;
  b := 43;
  InitItem<Word>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.Test4;
var
  a, b: Integer;
begin
  a := 5;
  b := 43;
  InitItem<Integer>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.Test8;
var
  a, b: Int64;
begin
  a := 5;
  b := 43;
  InitItem<Int64>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.Test0;
type
  t0 = record end;
var
  a: t0;
  ok: Boolean;
begin
  CheckTrue(sizeof(t0) = 0);
  ok := False;
  try
    InitItem<t0>(a);
  except
    ok := True;
  end;
  CheckTrue(ok);
end;

procedure TsgItemTest.TestOtherSize;
var
  a, b: t3;
begin
  CheckTrue(sizeof(t3) = 3);
  a.a := 12;
  a.b := 45;
  a.c := 78;
  b.a := 5;
  b.b := 145;
  b.c := 178;
  InitItem<t3>(a);
  item.Assign(b);
  CheckTrue(a.a = b.a);
  CheckTrue(a.b = b.b);
  CheckTrue(a.c = b.c);
end;

procedure TsgItemTest.TestItem;
var
  i: Integer;
  a, b: t7;
begin
  CheckTrue(sizeof(t7) = 7);
  for i := 0 to High(t7) do
  begin
    a[i] := 23;
    b[i] := i;
  end;
  InitItem<t7>(a);
  item.Assign(b);
  for i := 0 to High(t7) do
    CheckTrue(a[i]= b[i]);
end;

procedure TsgItemTest.TestManaged;
var
  a, b, c: TPerson;
begin
  // record with managed fields
  a := TPerson.From('Peter');
  a.id := 1;
  b := TPerson.From('Nick');
  b.id := 43;
  InitItem<TPerson>(a);
  System.CopyRecord(@c, @a, Meta.TypeInfo);
  CheckTrue(a.id = c.id);
  CheckTrue(a.name = c.name);
  item.Assign(b);
  CheckTrue(a.id = b.id);
  CheckTrue(a.name = b.name);
  item.Free;
  CheckTrue(a.name = '');
end;

procedure TsgItemTest.TestVariant;
var
  a, b: Variant;
begin
  // record with managed fields
  a := 'Peter';
  b := 12.45;
  InitItem<Variant>(a);
  item.Assign(b);
  CheckTrue(SameValue(a, 12.45));
  item.Free;
  CheckTrue(a = 0);
end;

procedure TsgItemTest.TestObject;
var
  a, b, x: TIntId;
begin
  a := TIntId.Create;
  a.Id := 75;
  b := TIntId.Create;
  b.Id := 43;
  InitItem<TIntId>(a);
  x := a;
  item.Assign(b);
  CheckTrue(a.Id = b.Id);
  x.Free;
  b.Free;
end;

procedure TsgItemTest.TestInterface;
var
  a, b: IIntId;
begin
  a := TIntId.Create;
  a.Id := 75;
  b := TIntId.Create;
  b.Id := 43;
  InitItem<IIntId>(a);
  item.Assign(b);
  CheckTrue(a.Id = b.Id);
end;

procedure TsgItemTest.TestWeakRef;
type
  TWeakRef = record
    [Weak] Intf: IIntId;
  end;
var
  a, b: TWeakRef;
  owner: IIntId;
begin
  owner := TIntId.Create;
  owner.Id := 42;
  a.Intf := owner;
  b.Intf := nil;
  InitItem<TWeakRef>(a);
  CheckTrue(meta.h.HasWeakRef);
  item.Assign(b);
  CheckTrue(a.Intf = nil);
  b.Intf := owner;
  item.Assign(b);
  CheckTrue(a.Intf <> nil);
  CheckTrue(a.Intf.Id = 42);
  item.Free;
  CheckTrue(a.Intf = nil);
end;

procedure TsgItemTest.TestDynArray;
var
  a, b: TArray<Integer>;
begin
  a := [5, 75, 588];
  b := [43];
  InitItem<TArray<Integer>>(a);
  item.Assign(b);
  CheckTrue(Length(a) = 1);
  CheckTrue(a[0] = 43);
end;

procedure TsgItemTest.TestString;
var
  a, b: string;
begin
  a := 'string a';
  b := 'string b';
  InitItem<string>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.TestWideString;
var
  a, b: WideString;
begin
  a := 'string a';
  b := 'string b';
  InitItem<WideString>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

procedure TsgItemTest.TestRawByteString;
var
  a, b: RawByteString;
begin
  a := 'string a';
  b := 'string b';
  InitItem<RawByteString>(a);
  item.Assign(b);
  CheckTrue(a = b);
end;

{$EndRegion}

{$Region 'THeapPoolTest'}

procedure THeapPoolTest.SetUp;
begin
  inherited;
  HeapPool := THeapPool.Create;
end;

procedure THeapPoolTest.TearDown;
begin
  inherited;
  HeapPool.Free;
  HeapPool := nil;
end;

procedure THeapPoolTest._MemSegment;
const
  MemSize = 1024 * 4;
var
  s, s1: PMemSegment;
  before, last, after: PInteger;
  bv, av, lv: Integer;

  procedure CheckOther;
  var
    p, hr: PByte;
    freeSise, heapSize, occupiedSize: NativeUInt;
  begin
    p := PByte(s);
    hr := s.GetHeapRef;
    Check(p + sizeof(TMemSegment) = hr);
    freeSise := s.GetFreeSize;
    heapSize := s.GetHeapSize;
    occupiedSize := s.GetOccupiedSize;
    Check(freeSise + occupiedSize = heapSize - sizeof(TMemSegment));
  end;

  procedure FillSegment;
  var
    cnt: Cardinal;
    iv: PInteger;
  begin
    cnt := s.GetFreeSize div 4;
    while cnt > 0 do
    begin
      Check(cnt = s.GetFreeSize div 4);
      iv := PInteger(s.Occupy(4));
      Check(iv <> nil);
      iv^ := 123456;
      if cnt > 1 then
      begin
        Check(s.GetFreeSize > 0);
        Check(last^ = lv);
      end
      else
      begin
        Check(s.GetFreeSize = 0);
        Check(last^ = 123456)
      end;
      Check(bv = before^);
      Check(av = after^);
      Dec(cnt);
      CheckOther;
    end;
  end;

  procedure CheckSegment(FreeSize, SegmentSize: Cardinal);
  var
    p, hr: PByte;
    iv: PInteger;
  begin
    p := PByte(s);
    before := PInteger(p - sizeof(Integer));
    after := PInteger(p + SegmentSize);
    last := PInteger(PByte(after) - sizeof(Integer));
    bv := before^;
    av := after^;
    lv := last^;
    CheckOther;

    hr := s.GetHeapRef;
    Check(hr = p + sizeof(TMemSegment));
    Check(s.GetFreeSize = freeSize);
    iv := PInteger(s.Occupy(4));
    Check(s.GetFreeSize = freeSize - 4);
    Check(iv^ = 0);
    CheckOther;
  end;

var
  n, FreeSize, HeapSize: Cardinal;
begin
  HeapSize := MemSize;
  TMemSegment.NewSegment(s, HeapSize);
  try
    FreeSize := HeapSize - sizeof(TMemSegment);
    CheckSegment(FreeSize, HeapSize);
    FillSegment;

    HeapSize := HeapSize + MemSize;
    TMemSegment.IncreaseHeapSize(s, HeapSize);
    CheckSegment(MemSize, HeapSize);
    FillSegment;

    for n := 0 to 3 do
    begin
      TMemSegment.NewSegment(s1, MemSize);
      try
        HeapSize := HeapSize + MemSize;
        TMemSegment.IncreaseHeapSize(s, HeapSize);
        CheckSegment(MemSize, HeapSize);
        FillSegment;
      finally
        FreeMem(s1);
      end;
    end;
  finally
    FreeMem(s);
  end;
end;

procedure THeapPoolTest._hMeta;
var
  size: Integer;
  h: hMeta;
begin
  size := sizeof(hMeta);
  CheckTrue(size = 4);
  h := hMeta.From(System.TTypeKind.tkMRecord, True, True);
  CheckTrue(h.TypeKind = System.TTypeKind.tkMRecord);
  CheckTrue(h.ManagedType);
  CheckTrue(h.HasWeakRef);
  CheckTrue(not h.RangeCheck);
  CheckTrue(not h.Notification);
  CheckTrue(not h.OwnedObject);
  CheckTrue(h.RemoveAction = TRemoveAction(0));
  CheckTrue(not h.Segmented);
  CheckTrue(h.SeedValue = 25117);
  CheckTrue(h.Valid);
  h.Segmented := True;
  CheckTrue(h.Segmented);
  h.RemoveAction := TRemoveAction.Other;
  CheckTrue(not h.OwnedObject);
  CheckTrue(h.RemoveAction = TRemoveAction.Other);
  CheckTrue(h.SeedValue = 25117);
end;

procedure THeapPoolTest._CreateRegion;
var
  i: Integer;
  r: PSegmentedRegion;
  head, newNode: PListNode;
  meta: PsgItemMeta;
begin
  meta := SysCtx.CreateMeta<TListNode>;
  r := HeapPool.CreateRegion(meta);
  try
    head := nil;
    for i := 1 to ItemsCount do
    begin
      newNode := r.Region.Alloc(sizeof(TListNode));
      newNode.next := head;
      newNode.n := i;
      head := newNode;
    end;
  finally
    r.Free;
  end;
end;

procedure THeapPoolTest._CreateUnbrokenRegion;
var
  i, j: Integer;
  r: PUnbrokenRegion;
  p, q, b: PListNode;
  a: TArray<NativeUInt>;
  pa, qa, a0, a1: NativeUInt;
  meta: PsgItemMeta;
begin
  meta := SysCtx.CreateMeta<TListNode>;
  r := HeapPool.CreateUnbrokenRegion(meta);
  try
    q := nil;
    for i := 0 to ItemsCount - 1 do
    begin
      p := PListNode(r.AddItem);
      b := PListNode(r.GetItemPtr(i));
      Check(p = b);
      p.next := p;
      p.n := i + 1;
      if q <> nil then
      begin
        pa := NativeUInt(p);
        qa := NativeUInt(q);
        if qa + sizeof(TListNode) <> pa then
        begin
          // was there moving data to a new block?
          CheckTrue(p.n = i + 1);
          CheckTrue(p.next = p);
        end;

        // read the value from the heap as from an array
        SetLength(a, i + 1);
        // copy data
        for j := 0 to i do
        begin
          b := PListNode(r.GetItemPtr(j));
          a[j] := NativeUInt(b);
          CheckTrue(b.n = j + 1);
        end;

        // check for continuity of addresses
        for j := 1 to i do
        begin
          a0 := a[j - 1];
          a1 := a[j];
          CheckTrue(a0 + sizeof(TListNode) = a1);
        end;
      end;
      q := p;
    end;
  finally
    r.Free;
  end;
end;

{$EndRegion}

{$Region 'TsgTupleMetaTest'}

function AlignTupleSize(Size: Integer): Integer;
begin
  Result := ((Size + SizeOf(Pointer) - 1) div SizeOf(Pointer)) * SizeOf(Pointer);
end;

procedure TsgTupleMetaTest.SetUp;
begin
  inherited;
end;

procedure TsgTupleMetaTest.TearDown;
begin
  inherited;
end;

procedure TsgTupleMetaTest._TupleOffset;
var
  te: TsgTupleElementMeta;
  offset: Integer;
  b1, b2: Byte;
  w1, w2: Word;
  d1, d2: Double;
  i1, i2: Integer;
  s1, s2: string;
  p1, p2: TPerson;
  bytes: array [0 .. 63] of Byte;
  ptr1, ptr2: Pointer;
  i: Integer;
begin
  // Byte
  te.Init<Byte>;
  CheckTrue(te.Meta.ItemSize = 1);
  CheckTrue(te.Meta.h.TypeKind = TTypeKind.tkInteger);
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = 1);
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = AlignTupleSize(1), 'byte aligned');
  CheckTrue(not Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  b1 := 123; b2 := 75;
  te.Assign(te.Meta, @b1, @b2);
  CheckTrue(b1 = 75);

  // Word
  te.Init<Word>;
  CheckTrue(te.Meta.ItemSize = 2);
  CheckTrue(te.Meta.h.TypeKind = TTypeKind.tkInteger);
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = 2);
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = AlignTupleSize(2), 'word aligned');
  CheckTrue(not Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  w1 := 12349; w2 := 705;
  te.Assign(te.Meta, @w1, @w2);
  CheckTrue(w1 = 705);

  // Integer
  te.Init<Integer>;
  CheckTrue(te.Meta.ItemSize = SizeOf(Integer));
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = SizeOf(Integer));
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = AlignTupleSize(SizeOf(Integer)));
  CheckTrue(not Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  i1 := 12279349; i2 := 70564;
  te.Assign(te.Meta, @i1, @i2);
  CheckTrue(i1 = 70564);

  // Check the clearing and assignment of data not aligned to the word boundary.
  for i := 0 to 8 do
  begin
    ptr1 := @bytes[i];
    ptr2 := @bytes[i + 11];
    if Odd(NativeUInt(ptr1)) then
      break;
  end;
  te.Assign(te.Meta, ptr2, @i2);
  CheckTrue(Integer(ptr2^) = 70564);
  te.Assign(te.Meta, ptr1, ptr2);
  CheckTrue(Integer(ptr1^) = 70564);

  // Double
  te.Init<Double>;
  CheckTrue(te.Meta.ItemSize = 8);
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = 8);
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = 8);
  CheckTrue(not Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  d1 := 12279349.34; d2 := 70564.567;
  te.Assign(te.Meta, @d1, @d2);
  CheckTrue(SameValue(d1, 70564.567));

  // Check the clearing and assignment of data not aligned to the word boundary.
  for i := 0 to 8 do
  begin
    ptr1 := @bytes[i];
    ptr2 := @bytes[i + 11];
    if Odd(NativeUInt(ptr1)) then
      break;
  end;
  te.Assign(te.Meta, ptr2, @d2);
  CheckTrue(SameValue(Double(ptr2^), 70564.567));
  te.Assign(te.Meta, ptr1, ptr2);
  CheckTrue(SameValue(Double(ptr1^), 70564.567));

  // string
  te.Init<string>;
  CheckTrue(te.Meta.ItemSize = SizeOf(string), 'string size');
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = SizeOf(string), 'string unaligned');
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = AlignTupleSize(SizeOf(string)), 'string aligned');
  CheckTrue(Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  s1 := '12279349'; s2 := '70564';
  te.Free(te.Meta, @s1);
  CheckTrue(s1 = '');
  te.Assign(te.Meta, @s1, @s2);
  CheckTrue(s1 = '70564');

  // TPerson
  te.Init<TPerson>;
  CheckTrue(te.Meta.ItemSize = SizeOf(TPerson), 'person size');
  offset := te.NextTupleOffset(False);
  CheckTrue(offset = SizeOf(TPerson), 'person unaligned');
  offset := te.NextTupleOffset(True);
  CheckTrue(offset = AlignTupleSize(SizeOf(TPerson)), 'person aligned');
  CheckTrue(Assigned(te.Free));
  CheckTrue(Assigned(te.Assign));
  p1 := TPerson.From('sd12279349');
  p1.id := 45;
  p2 := TPerson.From('er70564');
  p2.id := 545;
  te.Free(te.Meta, @p1);
  CheckTrue(p1.name = '');
  CheckTrue(p1.id = 45);
  te.Assign(te.Meta, @p1, @p2);
  CheckTrue(p1.name = 'er70564');
  CheckTrue(p1.id = 545);
end;

procedure TsgTupleMetaTest._MakePair;
var
  PairMeta, PairMetaAligned: TsgTupleMeta;
  te0, te1: PsgTupleElementMeta;
begin
  // create a pair without alignment
  PairMeta.MakePair<TVector, string>(nil, False);
  // check total size, element addresses and offsets
  te0 := PairMeta.Get(0);
  te1 := PairMeta.Get(1);
  CheckTrue(te0.Size = sizeof(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(PairMeta.Size = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
  // create a word-aligned pair
  PairMetaAligned.MakePair<TVector, string>(nil, True);
  // check total size, element addresses and offsets
  te0 := PairMetaAligned.Get(0);
  te1 := PairMetaAligned.Get(1);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(PairMetaAligned.Size = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
end;

procedure TsgTupleMetaTest._MakeTrio;
var
  TrioMeta: TsgTupleMeta;
  te0, te1, te2: PsgTupleElementMeta;
begin
  // create a pair without alignment
  TrioMeta.MakeTrio<Pointer, TVector, Integer>(nil, True);
  // check total size, element addresses and offsets
  te0 := TrioMeta.Get(0);
  te1 := TrioMeta.Get(1);
  te2 := TrioMeta.Get(2);
  CheckTrue(te0.Size = SizeOf(Pointer));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(TVector));
  CheckTrue(te1.Offset = SizeOf(Pointer));
  CheckTrue(te2.Size = SizeOf(Integer));
  CheckTrue(te2.Offset = SizeOf(Pointer) + SizeOf(TVector));
  CheckTrue(TrioMeta.Size = SizeOf(Pointer) + SizeOf(TVector) + AlignTupleSize(SizeOf(Integer)));
end;

procedure TsgTupleMetaTest._MakeQuad;
var
  QuadMeta: TsgTupleMeta;
  te0, te1, te2, te3: PsgTupleElementMeta;
begin
  // create a pair without alignment
  QuadMeta.MakeQuad<Pointer, TVector, TPerson, Integer>(nil, True);
  // check total size, element addresses and offsets
  te0 := QuadMeta.Get(0);
  te1 := QuadMeta.Get(1);
  te2 := QuadMeta.Get(2);
  te3 := QuadMeta.Get(3);
  CheckTrue(te0.Size = SizeOf(Pointer));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(TVector));
  CheckTrue(te1.Offset = SizeOf(Pointer));
  CheckTrue(te2.Size = SizeOf(TPerson));
  CheckTrue(te2.Offset = SizeOf(Pointer) + SizeOf(TVector));
  CheckTrue(te3.Size = SizeOf(Integer));
  CheckTrue(te3.Offset = SizeOf(Pointer) + SizeOf(TVector) + SizeOf(TPerson));
  CheckTrue(QuadMeta.Size = SizeOf(Pointer) + SizeOf(TVector) + SizeOf(TPerson) +
    AlignTupleSize(SizeOf(Integer)));
end;

procedure TsgTupleMetaTest._Cat;
var
  tupleMeta: TsgTupleMeta;
  Trio: TsgTupleMeta;
  te0, te1, te2, te3, te4: PsgTupleElementMeta;
begin
  tupleMeta.MakePair<TVector, string>(nil, True);
  Trio.MakeTrio<Pointer, TPerson, Integer>(nil, True);
  tupleMeta.Cat(Trio, nil, True);
  // check total size, element addresses and offsets
  te0 := tupleMeta.Get(0);
  te1 := tupleMeta.Get(1);
  te2 := tupleMeta.Get(2);
  te3 := tupleMeta.Get(3);
  te4 := tupleMeta.Get(4);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(te2.Size = SizeOf(Pointer));
  CheckTrue(te2.Offset = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
  CheckTrue(te3.Size = SizeOf(TPerson));
  CheckTrue(te3.Offset = SizeOf(TVector) + AlignTupleSize(SizeOf(string)) +
    AlignTupleSize(SizeOf(Pointer)));
  CheckTrue(te4.Size = SizeOf(Integer));
  CheckTrue(te4.Offset = SizeOf(TVector) + AlignTupleSize(SizeOf(string)) +
    AlignTupleSize(SizeOf(Pointer)) + AlignTupleSize(SizeOf(TPerson)));
  CheckTrue(tupleMeta.Size = te4.Offset + AlignTupleSize(SizeOf(Integer)));
end;

procedure TsgTupleMetaTest._Add;
var
  tupleMeta: TsgTupleMeta;
  te0, te1, te2: PsgTupleElementMeta;
begin
  // create a pair without alignment
  tupleMeta.MakePair<TVector, string>(nil, True);
  CheckTrue(tupleMeta.Count = 2);
  // check total size, element addresses and offsets
  te0 := tupleMeta.Get(0);
  te1 := tupleMeta.Get(1);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(tupleMeta.Size = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
  tupleMeta.Add<Byte>(nil, True);
  te0 := tupleMeta.Get(0);
  te1 := tupleMeta.Get(1);
  te2 := tupleMeta.Get(2);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(te2.Size = 1);
  CheckTrue(te2.Offset = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
  CheckTrue(tupleMeta.Size = te2.Offset + AlignTupleSize(1));
end;

procedure TsgTupleMetaTest._Insert;
var
  Tuple: TsgTupleMeta;
  te0, te1, te2: PsgTupleElementMeta;
begin
  // create a pair without alignment
  Tuple.MakePair<TVector, string>(nil, True);
  // check total size, element addresses and offsets
  te0 := Tuple.Get(0);
  te1 := Tuple.Get(1);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(Tuple.Size = SizeOf(TVector) + AlignTupleSize(SizeOf(string)));
  Tuple.Insert<Byte>(nil, True);
  te0 := Tuple.Get(0);
  te1 := Tuple.Get(1);
  te2 := Tuple.Get(2);
  CheckTrue(te0.Size = 1);
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(TVector));
  CheckTrue(te1.Offset = AlignTupleSize(1));
  CheckTrue(te2.Size = SizeOf(string));
  CheckTrue(te2.Offset = AlignTupleSize(1) + SizeOf(TVector));
  CheckTrue(Tuple.Size = te2.Offset + AlignTupleSize(SizeOf(string)));
end;

{$EndRegion}

{$Region 'TsgTupleTest'}

procedure TsgTupleTest.SetUp;
begin
  inherited;
end;

procedure TsgTupleTest.TearDown;
begin
  inherited;
end;

procedure TsgTupleTest._TupleOffset;
var
  Meta: TsgTupleMeta;
  tuple: TsgTuple;
  buf: array [0 .. 63] of Byte;
  value: Integer;
  i: Integer;
begin
  Meta.MakeTrio<Pointer, TVector, Integer>(nil, True);
  CheckTrue(Meta.Count = 3);
  for i := 0 to 2 do
    CheckTrue(Meta.Get(i).Offset mod SizeOf(Pointer) = 0);
  CheckTrue(Meta.Get(0).Offset = 0);
  CheckTrue(Meta.Get(1).Offset = SizeOf(Pointer));
  CheckTrue(Meta.Get(2).Offset = SizeOf(Pointer) + SizeOf(TVector));
  CheckTrue(Meta.Size = SizeOf(Pointer) + SizeOf(TVector) +
    AlignTupleSize(SizeOf(Integer)));

  FillChar(buf, SizeOf(buf), 0);
  tuple.MakeTuple(@buf[0], Meta);
  value := 20261125;
  tuple.Get(2).Assign(@value);
  CheckTrue(PInteger(@buf[Meta.Get(2).Offset])^ = value);
  CheckTrue(buf[Meta.Get(2).Offset - 1] = 0);
end;

procedure TsgTupleTest._Assign;
type
  TMyRecord = packed record
    p: Pointer;
    v: TVector;
    i: Integer;
  end;
var
  Trio: TsgTupleMeta;
  te0, te1, te2: PsgTupleElementMeta;
//  r: PMemoryRegion;
//  a, b: TMyRecord;
begin
  // create a pair without alignment
  Trio.MakeTrio<Pointer, TVector, Integer>(nil, False);
  // check total size, element addresses and offsets
  te0 := Trio.Get(0);
  te1 := Trio.Get(1);
  te2 := Trio.Get(2);
  CheckTrue(te0.Size = SizeOf(Pointer));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(TVector));
  CheckTrue(te1.Offset = SizeOf(Pointer));
  CheckTrue(te2.Size = SizeOf(Integer));
  CheckTrue(te2.Offset = SizeOf(Pointer) + SizeOf(TVector));
  CheckTrue(Trio.Size = SizeOf(Pointer) + SizeOf(TVector) + SizeOf(Integer));
  // get meta
//  r := Trio.MakeTupleRegion([]);
//  a.p := @Self;
//  a.v.x := 1.5;
//  a.v.y := 2;
//  a.v.z := 3;
//  a.i := 15;
//  r.Meta.AssignItem(@b, @a);
//  CheckTrue(b.p = a.p);
//  CheckTrue(SameValue(b.v.x, a.v.x));
//  CheckTrue(SameValue(b.v.y, a.v.y));
//  CheckTrue(SameValue(b.v.z, a.v.z));
//  CheckTrue(b.i = a.i);
end;

procedure TsgTupleTest._AssignPart;
type
  TMyRecord2 = packed record
    v: TVector;
    s: string;
    i: Integer;
  end;
var
  meta: TsgTupleMeta;
  te0, te1, te2: PsgTupleElementMeta;
//  rgn: PMemoryRegion;
//  a, b: TMyRecord2;
//  item: PsgItemMeta;
begin
  // create a pair without alignment
  meta.MakeTrio<TVector, string, Integer>(nil, False);

  // check total size, element addresses and offsets
  te0 := meta.Get(0);
  te1 := meta.Get(1);
  te2 := meta.Get(2);
  CheckTrue(te0.Size = SizeOf(TVector));
  CheckTrue(te0.Offset = 0);
  CheckTrue(te1.Size = SizeOf(string));
  CheckTrue(te1.Offset = SizeOf(TVector));
  CheckTrue(te2.Size = SizeOf(Integer));
  CheckTrue(te2.Offset = SizeOf(TVector) + SizeOf(string));
  CheckTrue(meta.Size = SizeOf(TVector) + SizeOf(string) + SizeOf(Integer));

  // get meta
//  rgn := meta.MakeTupleRegion;
//  a.s := 'qwerty';
//  a.v.x := 1.5;
//  a.v.y := 2;
//  a.v.z := 3;
//  a.i := 15;
//  item := rgn.Meta;
//  item.AssignItem(@b, @a);
//  CheckTrue(b.s = a.s);
//  CheckTrue(SameValue(b.v.x, a.v.x));
//  CheckTrue(SameValue(b.v.y, a.v.y));
//  CheckTrue(SameValue(b.v.z, a.v.z));
//  CheckTrue(b.i = a.i);
end;

(*
procedure TsgTupleMetaTest._GoodAssignPart;
var
  meta: TsgTupleMeta;
  rgn: PMemoryRegion;
  tuple1, tuple2: TsgTuple;
  ptr: Pointer;
  pv: PVector;
  ps: PChar;
  pi: PInteger;
begin
  meta.MakeTrio<TVector, string, Integer>(nil, True);
  rgn := meta.MakeTupleRegion;
  tuple1 := rgn[5];
  tuple2 := rgn[7];
  tuple1.Assign(rgn[7]);
  ptr := tuple.tie(0);
  pi := tuple.tie<TVector>(0);
  ps := tuple.tie<string>(1);
  pv := tuple.tie<Integer>(2);
end;
*)

{$EndRegion}

{$Region 'TestTSharedRegion'}

procedure TestTSharedRegion.SetUp;
begin
  Meta := SysCtx.CreateMeta<TTestRecord>;
  Region.Init(Meta, 5000);
end;

procedure TestTSharedRegion.TearDown;
begin
  Region.Free;
end;

procedure TestTSharedRegion.TestAlloc;
begin
  Descr.Count := 5;
  Region.Alloc(Descr);
  CheckTrue(Descr.Items <> nil);
  CheckTrue(Descr.Count = 5);
  a := PTestRecord(Descr.Items);
  a.Init(45, 1);
  a.s := 'a';
  b := PTestRecord(PByte(a) + sizeof(TTestRecord));
  b.Init(46, 2);
  b.s := 'b';
  c := PTestRecord(PByte(b) + sizeof(TTestRecord));
  c.Init(47, 3);
  c.s := 'c';
  d := PTestRecord(PByte(c) + sizeof(TTestRecord));
  d.Init(48, 4);
  d.s := 'd';
  e := PTestRecord(PByte(d) + sizeof(TTestRecord));
  e.Init(49, 5);
  e.s := 'e';
end;

procedure TestTSharedRegion.TestFreeMem;
begin
  TestAlloc;
  Region.FreeMem(Descr);
end;

procedure TestTSharedRegion.TestRealloc;
begin
  TestAlloc;
  Region.Realloc(Descr, 20);
  CheckTrue(Descr.Items <> nil);
  CheckTrue(Descr.Count = 20);
end;

{$EndRegion}

{$Region 'TestTsgArray'}

procedure TestTsgArray.SetUp;
begin
  Meta := SysCtx.CreateMeta<TTestRecord>;
  Region.Init(Meta, 5000);
end;

procedure TestTsgArray.TearDown;
begin
  Region.Free;
end;

procedure TestTsgArray.TestSetCount;
var
  List: TsgArray<TTestRecord>;
  i: Integer;
  p: PTestRecord;
begin
  List.Init(@Region, 16);
  for i := 0 to 15 do
  begin
    p := List.Items[i];
    p.Init(i, i + 1);
    p.e.tag := i;
    p.s := IntToStr(i);
  end;
  List.Free;
end;

procedure TestTsgArray.TestAdd;
var
  List: TsgArray<TTestRecord>;
  i, j: Integer;
  a: TTestRecord;
  p: PTestRecord;
begin
  List.Init(@Region, ItemsCount);
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i + 1);
    a.e.tag := i;
    p := List.Add;
    p^ := a;
    CheckTrue(List.Count = i);

    p := List.Items[i - 1];
    CheckTrue(p.v = i);
    CheckTrue(a.Equals(p^));

    for j := 1 to i do
    begin
      a.Init(j, j + 1);
      a.e.tag := j;
      p := List.Items[j - 1];
      CheckTrue(p.v = j);
      CheckTrue(a.Equals(p^));
    end;
  end;
  List.Free;
end;

procedure TestTsgArray.TestAppendAndIndexAcrossRuns;
var
  List: TsgArray<TTestRecord>;
  first: Pointer;
  p: PTestRecord;
  i: Integer;
begin
  List.Init(@Region, 8);
  p := List.Add;
  p^.Init(0, 0);
  first := Pointer(p);
  for i := 1 to 599 do
  begin
    p := List.Add;
    p^.Init(i, i);
  end;
  for i := 0 to 599 do
    CheckTrue(List.Items[i]^.v = i);
  CheckTrue(Pointer(List.Items[0]) = first);
  List.Free;
end;

procedure TestTsgArray.TestDelete;
const
  N = 400;
var
  List1, List2: TsgArray<TTestRecord>;
  i: Integer;
  a: TTestRecord;
  p: PTestRecord;
begin
  List1.Init(@Region, N);
  List2.Init(@Region, N);
  for i := 1 to N do
  begin
    a.Init(i, i + 1);
    a.e.tag := i;

    p := List1.Add;
    p^ := a;
    CheckTrue(List1.Count = i);
    p := List1.Items[i - 1];
    CheckTrue(p.v = i);
    CheckTrue(a.Equals(p^));

    p := List2.Add;
    p^ := a;
    CheckTrue(List2.Count = i);
    p := List2.Items[i - 1];
    CheckTrue(p.v = i);
    CheckTrue(a.Equals(p^));

  end;
end;

procedure TestTsgArray.TestInsert;
var
  List: TsgArray<TTestRecord>;
  i: Integer;
  a: TTestRecord;
  p: PTestRecord;
begin
  List.Init(@Region, ItemsCount);
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i + 1);
    a.e.tag := i;
    p := List.Insert(0);
    p^ := a;
    CheckTrue(List.Count = i);

    p := List.Items[0];
    CheckTrue(p.v = i);
    CheckTrue(a.Equals(p^));
  end;
  List.Free;
end;

{$EndRegion}

{$Region 'TestTsgList'}

procedure TestTsgList.SetUp;
begin
  List := TsgList<TTestRecord>.From(TTestRecord.GetMeta^, 64);
end;

procedure TestTsgList.TearDown;
begin
  List.Free;
end;

procedure TestTsgList.TestAdd;
var
  i, j: Integer;
  a, b: TTestRecord;
  p: PTestRecord;
  e: TsgListHelper.TEnumerator;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i + 1);
    a.e.tag := i;
    List.Add(a);
    CheckTrue(List.Count = i);
    // read and check the content
    b := List.Items[i - 1];
    if b.v <> i then
    CheckTrue(b.v = i);
    if not a.Equals(b) then
    CheckTrue(a.Equals(b));
    // check all previously added values
    for j := 1 to i do
    begin
      a.Init(j, j + 1);
      a.e.tag := j;
      b := List.Items[j - 1];
      if b.v <> j then
      CheckTrue(b.v = j);
      if not a.Equals(b) then
      CheckTrue(a.Equals(b));
    end;
  end;
  i := 0;
  e := List.GetEnumerator;
  while e.MoveNext do
  begin
    p := e.Current;
    Inc(i);
    if (p <> nil) and (p.e.tag <> i) then
    CheckTrue(p.e.tag = i);
  end;
  i := 0;
  for p in List do
  begin
    Inc(i);
    if (p <> nil) and (p.e.tag <> i) then
    CheckTrue(p.e.tag = i);
  end;
  CheckTrue(i = ItemsCount);
end;

procedure TestTsgList.TestAdd1;
var
  v, r: TTestRecord;
begin
  CheckTrue(List.Count = 0);
  v.Init(457, 0);
  List.Add(v);
  r := List.Items[0];
  CheckTrue(r.Equals(v));
end;

procedure TestTsgList.TestDelete;
var
  i: Integer;
  v, r: TTestRecord;
begin
  for i := 0 to 99 do
  begin
    v.Init(i, i);
    List.Add(v);
  end;
  CheckTrue(List.Count = 100);
  r := List.Items[5];
  CheckTrue(r.v = 5);
  List.Delete(5);
  CheckTrue(List.Count = 99);
  r := List.Items[5];
  CheckTrue(r.v = 6);
end;

procedure TestTsgList.TestInsert;
var
  i: Integer;
  v, r: TTestRecord;
begin
  for i := 0 to 99 do
  begin
    v.Init(i, i);
    List.Add(v);
  end;
  CheckTrue(List.Count = 100);
  r := List.Items[5];
  CheckTrue(r.v = 5);
  v.Init(225, 225);
  List.Insert(5, v);
  r := List.Items[5];
  CheckTrue(r.v = 225);
  r := List.Items[6];
  CheckTrue(r.v = 5);
end;

procedure TestTsgList.TestRemove;
var
  a: TTestRecord;
begin
  CheckTrue(List.IsEmpty);
  a.Init(1, 2);
  CheckTrue(List.Remove(a) = -1);
  CheckTrue(List.Count = 0);
end;

procedure TestTsgList.TestExchange;
var
  a, b, c, d, r: TTestRecord;
  j: Integer;
  i: Integer;
begin
  a.Init(1, 1);
  b.Init(23, 2);
  c.Init(45, 3);
  d.Init(-45, 4);
  List.Add(a);
  List.Add(b);
  i := 1;
  List.Add(c);
  List.Add(d);
  j := 3;
  List.Add(a);
  List.Add(a);
  r := List.Items[i];
  CheckTrue(r.Equals(b));
  r := List.Items[j];
  CheckTrue(r.Equals(d));
  List.Exchange(i, j);
  r := List.Items[i];
  CheckTrue(r.Equals(d));
  r := List.Items[j];
  CheckTrue(r.Equals(b));
end;

procedure TestTsgList.TestSort;
var
  i: Integer;
  a: TTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i);
    List.Add(a);
  end;
  CheckTrue(List.Count = ItemsCount);
  List.Reverse;
  for i := 0 to ItemsCount - 1 do
  begin
    a := List.Items[i];
    if a.v <> ItemsCount - i then
      CheckTrue(a.v = ItemsCount - i);
  end;
  List.Sort(TestRecordCompare);
  for i := 0 to ItemsCount - 1 do
  begin
    a := List.Items[i];
    CheckTrue(a.v = i + 1);
  end;
end;

procedure TestTsgList.TestReverse;
var
  i: Integer;
  a: TTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i);
    List.Add(a);
  end;
  List.Reverse;
  for i := 0 to ItemsCount - 1 do
  begin
    a := List.Items[i];
    if a.v <> ItemsCount - i then
      CheckTrue(a.v = ItemsCount - i);
  end;
end;

procedure TestTsgList.TestAssign;
const
  Cnt = 200;
var
  Source: TsgList<TTestRecord>;
  v, r, n: TTestRecord;
  p: PTestRecord;
  i, k: Integer;
begin
  k := List.Count;
  CheckTrue(k = 0);
  v.Init(25, 1);
  v.s := '123';
  Source := TsgList<TTestRecord>.From(TTestRecord.GetMeta^, 64);
  try
    Source.Add(v);
    for i := 1 to Cnt do
    begin
      n.Init(i, i * 2);
      n.s := IntToStr(i);
      Source.Add(n);
    end;
    System.CopyRecord(@r, @n, TypeInfo(TTestRecord));
    CheckTrue(r.Equals(n));
    k := List.Count;
    CheckTrue(k = 0);
    List.Assign(Source);
    CheckTrue(List.Count = Cnt + 1);
    p := Source.GetPtr(0);
    CheckTrue(p.s = '123');
    r := List.Items[0];
    CheckTrue(r.Equals(v));
    FinalizeRecord(@r, TypeInfo(TTestRecord));
  finally
    Source.Free;
  end;
end;

procedure TestTsgList.TestInsertAcrossRuns;
var
  a: TTestRecord;
  i: Integer;
begin
  for i := 600 downto 1 do
  begin
    a.Init(i, i);
    List.Insert(0, a);
  end;
  CheckTrue(List.Count = 600);
  for i := 0 to 599 do
    CheckTrue(List.Items[i].v = i + 1);
end;

procedure TestTsgList.TestDeleteAcrossRuns;
var
  a: TTestRecord;
  i: Integer;
begin
  for i := 1 to 600 do
  begin
    a.Init(i, i);
    List.Add(a);
  end;
  List.Delete(0);
  List.Delete(255);
  List.Delete(256);
  List.Delete(596);
  CheckTrue(List.Count = 596);
  CheckTrue(List.Items[0].v = 2);
  CheckTrue(List.Items[List.Count - 1].v = 599);
end;

procedure TestTsgList.TestSortAcrossRuns;
var
  a: TTestRecord;
  p300: PTestRecord;
  i: Integer;
begin
  for i := 1 to 600 do
  begin
    a.Init(601 - i, 601 - i);
    List.Add(a);
  end;
  p300 := List.GetPtr(300);
  List.Sort(TestRecordCompare);
  for i := 0 to 599 do
    CheckTrue(List.Items[i].v = i + 1);
  CheckTrue(List.GetPtr(300) = p300);
end;

procedure TestTsgList.TestDeleteThenAdd;
var
  a: TTestRecord;
  i: Integer;
begin
  for i := 1 to 600 do
  begin
    a.Init(i, i);
    List.Add(a);
  end;
  List.Delete(5);
  a.Init(9999, 9999);
  List.Add(a);
  CheckTrue(List.Count = 600);
  CheckTrue(List.Items[List.Count - 1].v = 9999);
end;

procedure TestTsgList.TestListPropertyAcrossRuns;
var
  a: TTestRecord;
  i: Integer;
begin
  for i := 1 to 600 do
  begin
    a.Init(i, i);
    List.Add(a);
  end;
  CheckTrue(List.List <> nil);
  CheckTrue(List.List[0].v = 1);
  CheckTrue(List.List[599].v = 600);
end;

{$EndRegion}

{$Region 'TsgRecordListTest'}

procedure TsgRecordListTest.SetUp;
begin
  List := TsgRecordList<TTestRecord>.From(TTestRecord.GetMeta^);
end;

procedure TsgRecordListTest.TearDown;
begin
  List.Free;
end;

procedure TsgRecordListTest._Add0;
var
  i: Integer;
  a, b: PTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a := List.Add;
    a.Init(i, i);
    a.e.tag := i;
    a.e.h.v := i + 1;
    CheckTrue(List.Count = i);
    // read and check content
    b := List.Items[i - 1];
    CheckTrue(b.v = i);
    CheckTrue(a.Equals(b^));
  end;
  CheckTrue(List.Count = ItemsCount);
  i := 0;
  b := List.Items[0];
  for a in List do
  begin
    if i = 0 then
      CheckTrue(b = a);
    Inc(i);
    CheckTrue(a.e.tag = i);
    CheckTrue(a.e.h.v = i + 1);
  end;
  CheckTrue(i = ItemsCount);
end;

procedure TsgRecordListTest._Add;
var
  i, j: Integer;
  a, b: TTestRecord;
  p: PTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i);
    a.e.tag := i;
    a.e.h.v := i + 1;
    List.Add(@a);
    CheckTrue(List.Count = i);
    // read and check content
    b := List.Items[i - 1]^;
    CheckTrue(b.v = i);
    CheckTrue(a.Equals(b));
    // check all previously added values
    for j := 1 to i do
    begin
      a.Init(j, i);
      a.e.tag := j;
      a.e.h.v := j + 1;
      p := List.Items[j - 1];
      CheckTrue(p <> nil);
      b := p^;
      CheckTrue(b.v = j);
      CheckTrue(a.Equals(b));
    end;
  end;
end;

procedure TsgRecordListTest._Delete;
var
  i: Integer;
  r: TTestRecord;
begin
  _Add0;
  CheckTrue(List.Count = ItemsCount);
  i := 99;
  r := List.Items[i]^;
  CheckTrue(r.v = 100);
  List.Delete(i);
  r := List.Items[i]^;
  CheckTrue(r.v = 101);
  CheckTrue(List.Count = ItemsCount - 1);
end;

procedure TsgRecordListTest._Exchange;
var
  a, b, c, d, r: TTestRecord;
  j: Integer;
  i: Integer;
begin
  a.Init(1, 1);
  b.Init(23, 2);
  c.Init(45, 3);
  d.Init(-45, 4);
  List.Add(@a);
  List.Add(@b);
  i := 1;
  List.Add(@c);
  List.Add(@d);
  j := 3;
  List.Add(@a);
  List.Add(@a);
  r := List.Items[i]^;
  CheckTrue(r.Equals(b));
  r := List.Items[j]^;
  CheckTrue(r.Equals(d));
  List.Exchange(i, j);
  r := List.Items[i]^;
  CheckTrue(r.Equals(d));
  r := List.Items[j]^;
  CheckTrue(r.Equals(b));
end;

procedure TsgRecordListTest._IndexOf;
var
  i: Integer;
  p: PTestRecord;
begin
  _Add0;
  CheckTrue(List.Count = ItemsCount);
  p := List.Items[20];
  i := List.IndexOf(p);
  CheckTrue(i = 20);
end;

procedure TsgRecordListTest._Reverse;
var
  i: Integer;
  p: PTestRecord;
begin
  _Add0;
  CheckTrue(List.Count = ItemsCount);
  List.Reverse;
  for i := 0 to ItemsCount - 1 do
  begin
    p := List.Items[i];
    CheckTrue(p.v = ItemsCount - i);
  end;
end;

function Compare(Item1, Item2: Pointer): Integer;
begin
  Result := PTestRecord(Item1).v - PTestRecord(Item2).v;
end;

procedure TsgRecordListTest._Sort;
var
  i: Integer;
  p: PTestRecord;
begin
  _Add0;
  CheckTrue(List.Count = ItemsCount);
  List.Reverse;
  List.Sort(Compare);
  for i := 0 to ItemsCount - 1 do
  begin
    p := List.Items[i];
    CheckTrue(p.v = i + 1);
  end;
end;

{$EndRegion}

{$Region 'TsgForwardListTest'}

procedure TsgForwardListTest.SetUp;
begin
  List.Init(TPerson.GetMeta1^);
  log.Init;
end;

procedure TsgForwardListTest.TearDown;
begin
  List.Free;
  log.Free;
end;

procedure TsgForwardListTest.DumpList;
var
  it: TsgForwardList<TPerson>.TIterator;
begin
  it := List.Front;
  while not it.Eol do
  begin
    log.print('Person id=', [it.Value.id, ', "', it.Value.name, '"']);
    it.Next;
  end;
end;

procedure TsgForwardListTest._Clear;
var
  p: TPerson;
  i, n: Integer;
begin
  n := sizeof(TsgForwardList<TPerson>.TItem);
  CheckTrue(n = sizeof(TCustomForwardList.TItem) + sizeof(TPerson));
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'p1';
  List.PushFront(p);
  CheckTrue(List.Count = 1);
  p.id := 2;
  p.name := 'p2';
  List.PushFront(p);
  CheckTrue(List.Count = 2);
  p.id := 3;
  p.name := 'p3';
  List.PushFront(p);
  CheckTrue(List.Count = 3);
  List.Clear;
  CheckTrue(List.Count = 0);
  for i := 1 to ItemsCount do
  begin
    p.id := i;
    p.name := 'p' + IntToStr(i);
    List.PushFront(p);
    CheckTrue(List.Count = i);
  end;
end;

procedure TsgForwardListTest._Empty;
var
  p: TPerson;
begin
  CheckTrue(List.Empty);
  p.id := 1;
  p.name := 'Smith';
  List.PushFront(p);
  CheckFalse(List.Empty);
end;

procedure TsgForwardListTest._Count;
var
  p: TPerson;
  i: Integer;
  it: TsgForwardList<TPerson>.TIterator;
  its: array [0..5] of TsgForwardList<TPerson>.TIterator;
  v: PPerson;
  n: Integer;
begin
  n := sizeof(TsgForwardList<TPerson>.TItem);
  CheckTrue(n = sizeof(TCustomForwardList.TItem) + sizeof(TPerson));
  CheckTrue(List.Count = 0);
  p.id := 0;
  p.name := 'Nick';
  it := List.PushFront;
  it.Value^ := p;
  CheckTrue(List.Count = 1);
  its[0] := it;
  for i := 1 to 5 do
  begin
    p.id := i;
    p.name := 'id_' + IntToStr(i);
    it := List.PushFront;
    it.Value^ := p;
    its[i] := it;
    v := it.Value;
    CheckTrue(v.id = p.id);
    CheckTrue(v.name = p.name);
  end;
  CheckTrue(List.Count = 6);
  it := List.Front;
  for i := 5 downto 0 do
  begin
    v := it.Value;
    CheckTrue(v.id = i);
    if i = 0 then
      CheckTrue(v.name = 'Nick')
    else
      CheckTrue(v.name = 'id_' + IntToStr(i));
    it.Next;
  end;
end;

procedure TsgForwardListTest._Front;
var
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(not it.Eol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  CheckTrue(not it.Eol);
end;

procedure TsgForwardListTest._PushFront;
var
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(not it.Eol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
end;

procedure TsgForwardListTest._InsertAfter;
var
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  it := List.InsertAfter(it, p);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
end;

procedure TsgForwardListTest._PopFront;
var
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopFront;
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopFront;
  CheckTrue(List.Count = 2);
  it := List.Front;
  CheckTrue(it.Value.id = 2);
  CheckTrue(it.Value.name = 'Leo');
  List.PopFront;
  CheckTrue(List.Count = 1);
  it := List.Front;
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'Nick');
  List.PopFront;
  CheckTrue(List.Empty);
end;

procedure TsgForwardListTest._Reverse;
const
  N = 400;
var
  i: Integer;
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
  pp: PPerson;
  s: string;
begin
  CheckTrue(List.Count = 0);
  for i := 0 to N do
  begin
    p.id := i;
    p.name := IntToStr(i);
    if i = 0 then
      it := List.PushFront
    else
      it := List.InsertAfter(it);
    it.Value^ := p;
    CheckTrue(List.Count = i + 1);
  end;

  i := 0;
  for pp in List do
  begin
    CheckTrue(pp.id = i);
    s := IntToStr(i);
    CheckTrue(pp.name = s);
    Inc(i);
  end;
  CheckTrue(i = N + 1);

  it := List.Front;
  for i := 0 to N do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Next;
  end;
  List.Reverse;
  it := List.Front;
  for i := 0 to N do
  begin
    CheckTrue(it.Value.id = N - i);
    CheckTrue(it.Value.name = IntToStr(N - i));
    it.Next;
  end;
end;

procedure TsgForwardListTest._Sort;
const
  N = 800;
var
  i, d: Integer;
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  for i := 0 to N do
  begin
    d := Random(100000);
    p.id := d;
    p.name := 'S' + IntToStr(d);
    List.PushFront(p);
  end;
  DumpList;
  log.SaveToFile('sort1.txt');
  List.Sort(PersonIdCompare1);
  it := List.Front;
  for i := 0 to N do
  begin
    if i = 0 then
      d := it.Value.id
    else
    begin
      CheckTrue(it.Value.id >= d);
      d := it.Value.id;
    end;
    it.Next;
  end;
  DumpList;
  log.SaveToFile('sort2.txt');
end;

procedure TsgForwardListTest._Eol;
const
  N = 500;
var
  i: Integer;
  it: TsgForwardList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  for i := 0 to N do
  begin
    p.id := i;
    p.name := IntToStr(i);
    List.PushFront(p);
  end;
  it := List.Front;
  i := N;
  while not it.Eol do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Next;
    Dec(i);
  end;
  CheckTrue(i = -1);
end;

procedure TsgForwardListTest.TestPointerStableAcrossGrowth;
var
  it: TsgForwardList<TPerson>.TIterator;
  p: Pointer;
  person: TPerson;
  i: Integer;
begin
  person.id := 1;
  person.name := 'first';
  it := List.PushFront;
  it.Value^ := person;
  p := Pointer(it.Item);
  for i := 1 to 1999 do
  begin
    person.id := i + 1;
    person.name := IntToStr(i + 1);
    List.PushFront(person);
  end;
  it.Item := TsgForwardList<TPerson>.PItem(p);
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'first');
end;

{$EndRegion}

{$Region 'TSplayTreeTest'}

function CompareDouble(const a, b): Integer;
begin
  if SameValue(Double(a), Double(b)) then
    Result := 0
  else if Double(a) < Double(b) then
    Result := -1
  else
    Result := 1;
end;

procedure TSplayTreeTest.SetUp;
var
  md: PsgItemMeta;
begin
  md := SysCtx.CreateMeta<TDoubleNode>;
  region := SysCtx.CreateRegion(md);
  region.Init(md, 1024 * 8);
  meta.allocator := TSegmentedAllocator<TDoubleNode>.Create(region);
  meta.comparator := CompareDouble;
  tree := TSplayTree<Double>.From(meta);
  log.Init;
end;

procedure TSplayTreeTest.TearDown;
begin
  tree.Free;
  log.Free;
end;

procedure TSplayTreeTest.DumpList;
begin

end;

procedure TSplayTreeTest._Insert;
begin
  tree.Insert(1);
  tree.Insert(2);
  tree.Insert(3);
  tree.Insert(4);
  tree.Insert(5);
  CheckTrue(tree.size = 5);
end;

procedure TSplayTreeTest._Insert2;
var
  n1, n2, n3: TSplayTree<System.Double>.PNode;
begin
  n1 := tree.Insert(1);
  n2 := tree.Insert(2);
  n3 := tree.Insert(3);
  CheckTrue(tree.size = 3);
  CheckTrue(n1.k = 1);
  CheckTrue(n2.k = 2);
  CheckTrue(n3.k = 3);
end;

procedure TSplayTreeTest._MinMax;
begin
  tree.Insert(2);
  tree.Insert(1);
  tree.Insert(3);
  CheckTrue(tree.size = 3);
  CheckTrue(tree.MinNode(tree.root).k = 1);
  CheckTrue(tree.MaxNode(tree.root).k = 3);
  tree.Remove(3);
  CheckTrue(tree.size = 2);
  CheckTrue(tree.root.k = 2);
  CheckTrue(tree.root.right = nil);
  CheckTrue(tree.root.left.k = 1);
end;

procedure TSplayTreeTest._Find;
var
  root: TSplayTree<Double>.PNode;
begin
  CheckTrue(tree.Find(1) = nil);
  CheckTrue(tree.Find(2) = nil);
  CheckTrue(tree.Find(3) = nil);
  tree.Insert(1);
  tree.Insert(2);
  tree.Insert(3);

  root := tree.root;
  CheckTrue(tree.Find(1).k = 1);
  root := tree.root;

  CheckTrue(tree.Find(2).k = 2);
  CheckTrue(root <> tree.root);
  root := tree.root;

  CheckTrue(tree.Find(3).k = 3);
  CheckTrue(root <> tree.root);
  root := tree.root;

  CheckTrue(tree.Find(8) = nil);
  CheckTrue(root = tree.root);
end;

procedure TSplayTreeTest._FindStatic;
var
  root: TSplayTree<Double>.PNode;
begin
  CheckTrue(tree.FindStatic(1) = nil);
  CheckTrue(tree.FindStatic(2) = nil);
  CheckTrue(tree.FindStatic(3) = nil);
  tree.Insert(-2);
  tree.Insert(1);
  tree.Insert(2);
  tree.Insert(3);

  tree.find(2);
  root := tree.root;
  CheckTrue(tree.FindStatic(1).k = 1);
  CheckTrue(root = tree.root);

  CheckTrue(tree.FindStatic(2).k = 2);
  CheckTrue(root = tree.root);

  CheckTrue(tree.FindStatic(3).k = 3);
  CheckTrue(root = tree.root);

  CheckTrue(tree.FindStatic(-2).k = -2);
  CheckTrue(tree.find(2) = tree.root);
end;

procedure TSplayTreeTest.TestPointerStableAcrossGrowth;
var
  p: TSplayTree<Double>.PNode;
  i: Integer;
begin
  p := tree.Insert(1234.5);
  for i := 1 to 2000 do
    tree.Insert(i * 2.0);
  CheckTrue(p.k = 1234.5);
end;

{$EndRegion}

{$Region 'TsgLinkedListTest'}

procedure TsgLinkedListTest.SetUp;
begin
  List.Init(TPerson.GetMeta^);
  log.Init;
end;

procedure TsgLinkedListTest.TearDown;
begin
  List.Free;
  log.Free;
end;

procedure TsgLinkedListTest.DumpList;
var
  it: TsgLinkedList<TPerson>.TIterator;
begin
  it := List.Front;
  while not it.Eol do
  begin
    log.print('Person id=', [it.Value.id, ', "', it.Value.name, '"']);
    it.Next;
  end;
end;

procedure TsgLinkedListTest._Clear;
var
  p: TPerson;
  i, n: Integer;
begin
  n := sizeof(TsgForwardList<TPerson>.TItem);
  CheckTrue(n = sizeof(TCustomForwardList.TItem) + sizeof(TPerson));
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'p1';
  List.PushBack(p);
  CheckTrue(List.Count = 1);
  p.id := 2;
  p.name := 'p2';
  List.PushBack(p);
  CheckTrue(List.Count = 2);
  p.id := 3;
  p.name := 'p3';
  List.PushBack(p);
  CheckTrue(List.Count = 3);
  List.Clear;
  CheckTrue(List.Count = 0);
  for i := 1 to ItemsCount do
  begin
    p.id := i;
    p.name := 'p' + IntToStr(i);
    if Odd(i) then
      List.PushBack(p)
    else
      List.PushFront(p);
    CheckTrue(List.Count = i);
  end;
end;

procedure TsgLinkedListTest._Empty;
var
  p: TPerson;
begin
  CheckTrue(List.Empty);
  p.id := 1;
  p.name := 'Smith';
  List.PushFront(p);
  CheckFalse(List.Empty);
end;

procedure TsgLinkedListTest._Count;
var
  p: TPerson;
  i: Integer;
begin
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  CheckTrue(List.Count = 1);
  for i := 1 to 5 do
    List.PushBack(p);
  CheckTrue(List.Count = 6);
end;

procedure TsgLinkedListTest._Front;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol and it.Bol);
  p.id := 1;
  p.name := 'Nick';
  List.PushBack(p);
  it := List.Front;
  CheckTrue(not it.Eol and not it.Bol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  CheckTrue(not it.Eol and not it.Bol);
end;

procedure TsgLinkedListTest._Back;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Back;
  CheckTrue(it.Eol and it.Bol);
  p.id := 1;
  p.name := 'Nick';
  List.PushBack(p);
  it := List.Back;
  CheckTrue(not it.Eol and not it.Bol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushBack(p);
  it := List.Back;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  CheckTrue(not it.Eol and not it.Bol);
end;

procedure TsgLinkedListTest._PushFront;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol and it.Bol);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(not it.Eol and not it.Bol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
end;

procedure TsgLinkedListTest._PushBack;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol and it.Bol);
  p.id := 1;
  p.name := 'Nick';
  List.PushBack(p);
  it := List.Front;
  CheckTrue(not it.Eol and not it.Bol);
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushBack(p);
  it := List.Back;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushBack(p);
  it := List.Back;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
end;

procedure TsgLinkedListTest._Insert;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol and it.Bol);
  p.id := 1;
  p.name := 'Nick';
  List.Insert(it, p);

  it := List.Front;
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'Nick');

  p.id := 2;
  p.name := 'Leo';
  List.Insert(it, p);
  it := List.Front;
  CheckTrue(it.Value.id = 2);
  CheckTrue(it.Value.name = 'Leo');
  it := List.Back;
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'Nick');

  p.id := 3;
  p.name := 'Li';
  List.Insert(it, p);
  CheckTrue(list.Count = 3);
  it := List.Front;
  CheckTrue(it.Value.id = 2);
  CheckTrue(it.Value.name = 'Leo');
  it.Next;
  CheckTrue(it.Value.id = 3);
  CheckTrue(it.Value.name = 'Li');
  it.Next;
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'Nick');
end;

procedure TsgLinkedListTest._PopFront;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopFront;
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopFront;
  CheckTrue(List.Count = 2);
  it := List.Front;
  CheckTrue(it.Value.id = 2);
  CheckTrue(it.Value.name = 'Leo');
  List.PopFront;
  CheckTrue(List.Count = 1);
  it := List.Front;
  CheckTrue(it.Value.id = 1);
  CheckTrue(it.Value.name = 'Nick');
  List.PopFront;
  CheckTrue(List.Empty);
end;

procedure TsgLinkedListTest._PopBack;
var
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushBack(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopBack;
  CheckTrue(List.Count = 0);
  p.id := 1;
  p.name := 'Nick';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 2;
  p.name := 'Leo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  p.id := 3;
  p.name := 'Neo';
  List.PushFront(p);
  it := List.Front;
  CheckTrue(it.Value.id = p.id);
  CheckTrue(it.Value.name = p.name);
  List.PopBack;
  CheckTrue(List.Count = 2);
  it := List.Back;
  CheckTrue(it.Value.id = 2);
  CheckTrue(it.Value.name = 'Leo');
  List.PopBack;
  CheckTrue(List.Count = 1);
  it := List.Back;
  CheckTrue(it.Value.id = 3);
  CheckTrue(it.Value.name = 'Neo');
  List.PopBack;
  CheckTrue(List.Empty);
end;

procedure TsgLinkedListTest._Reverse;
const
  N = 400;
var
  i: Integer;
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
  pp: PPerson;
  s: string;
begin
  CheckTrue(List.Count = 0);
  for i := 0 to N do
  begin
    p.id := i;
    p.name := IntToStr(i);
    List.PushBack(p);
  end;

  i := 0;
  for pp in List do
  begin
    CheckTrue(pp.id = i);
    s := IntToStr(i);
    CheckTrue(pp.name = s);
    Inc(i);
  end;
  CheckTrue(i = N + 1);

  it := List.Front;
  for i := 0 to N do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Next;
  end;
  List.Reverse;
  it := List.Front;
  for i := 0 to N do
  begin
    CheckTrue(it.Value.id = N - i);
    CheckTrue(it.Value.name = IntToStr(N - i));
    it.Next;
  end;
  it := List.Back;
  for i := 0 to N do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Prev;
  end;
end;

procedure TsgLinkedListTest._Sort;
const
  N = 500;
var
  i, d: Integer;
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  for i := 0 to N do
  begin
    d := Random(100000);
    p.id := d;
    p.name := 'S' + IntToStr(d);
    List.PushFront(p);
  end;
  DumpList;
  log.SaveToFile('sort1.txt');
  List.Sort(PersonIdCompare);
  it := List.Front;
  for i := 0 to N do
  begin
    if i = 0 then
     d := it.Value.id
    else
    begin
      CheckTrue(it.Value.id >= d);
      d := it.Value.id;
    end;
    it.Next;
  end;
  DumpList;
  log.SaveToFile('sort2.txt');
end;

procedure TsgLinkedListTest._Eol;
var
  i: Integer;
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  for i := 0 to 9 do
  begin
    p.id := i;
    p.name := IntToStr(i);
    List.PushBack(p);
  end;
  it := List.Front;
  i := 0;
  while not it.Eol do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Next;
    Inc(i);
  end;
  CheckTrue(i = 10);
end;

procedure TsgLinkedListTest._Bol;
var
  i: Integer;
  it: TsgLinkedList<TPerson>.TIterator;
  p: TPerson;
begin
  CheckTrue(List.Count = 0);
  it := List.Front;
  CheckTrue(it.Eol);
  for i := 0 to 9 do
  begin
    p.id := i;
    p.name := IntToStr(i);
    List.PushFront(p);
  end;
  it := List.Back;
  i := 0;
  while not it.Bol do
  begin
    CheckTrue(it.Value.id = i);
    CheckTrue(it.Value.name = IntToStr(i));
    it.Prev;
    Inc(i);
  end;
  CheckTrue(i = 10);
end;

{$EndRegion}

{$Region 'TsgHasherTest'}

procedure TsgHasherTest.TestByte;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: Byte;
begin
  meta.Init<Byte>;
  hasher := TsgHasher.From(@meta);
  a := 123;
  b := 123;
  c := 56;
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestWord;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: Word;
begin
  meta.Init<Word>;
  hasher := TsgHasher.From(@meta);
  a := 123;
  b := 123;
  c := 456;
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestInt32;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: Integer;
begin
  meta.Init<Integer>;
  hasher := TsgHasher.From(@meta);
  a := 123;
  b := 123;
  c := 456;
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestInt64;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: Int64;
begin
  meta.Init<Int64>;
  hasher := TsgHasher.From(@meta);
  a := 123456;
  b := 123456;
  c := 456471456;
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestShortString;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: string[40];
begin
  meta.Init<ShortString>;
  hasher := TsgHasher.From(@meta);
  a := '1';
  b := '1';
  c := 'asd456';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
  a := '12';
  b := '12';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
  a := '123';
  b := '123';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestString;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: string;
begin
  meta.Init<string>;
  hasher := TsgHasher.From(@meta);
  a := '123';
  b := '123';
  c := 'asd456';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestWString;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: WideString;
begin
  meta.Init<WideString>;
  hasher := TsgHasher.From(@meta);
  a := '123';
  b := '123';
  c := 'asd456';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

procedure TsgHasherTest.TestAnsiString;
var
  hasher: TsgHasher;
  meta: TsgItemMeta;
  a, b, c: AnsiString;
begin
  meta.Init<AnsiString>;
  hasher := TsgHasher.From(@meta);
  a := '123';
  b := '123';
  Check(hasher.Equals(@a, @b));
  Check(not hasher.Equals(@a, @c));
  Check(hasher.GetHash(@b) <> 0);
  Check(hasher.GetHash(@c) <> 0);
end;

{$EndRegion}

{$Region 'TsgHashMapTest'}

function VectorHash(const Value: PByte): Cardinal;
begin
  Result := Cardinal(PVector(Value)^.Hash);
end;

function VectorEquals(A, B: Pointer): Boolean;
begin
  Result := TVector(A^).Equals(TVector(B^));
end;

var
  VectorHasher: TsgHasher;

procedure TsgHashMapTest.SetUp;
const
  Comparer: TComparer = (
    Equals: VectorEquals;
    Hash: VectorHash);
begin
  VectorHasher := TsgHasher.From(Comparer);
  Map := TsgHashMap<TVector, Integer>.From(300, @VectorHasher, nil);
end;

procedure TsgHashMapTest.TearDown;
begin
  Map.Free;
end;

procedure TsgHashMapTest.GenPair(i: Integer; var pair: TsgPair<TVector, Integer>);
begin
  case i mod 5 of
    0: pair.Key := TVector.From(i, i + 0, 0);
    1: pair.Key := TVector.From(i, i + 1, i);
    2: pair.Key := TVector.From(i, i + 2, i * 2);
    3: pair.Key := TVector.From(i, i + 3, i * 3);
    4: pair.Key := TVector.From(i, i + 4, i * 4);
  end;
  pair.Value := i;
end;

procedure TsgHashMapTest.TestTemporaryPair;
var
  pair, a: TsgHashMap<TVector, Integer>.PPair;
begin
  pair := Map.GetTemporaryPair;
  GenPair(1, pair^);
  a := Map.Insert(pair^);
  CheckTrue(a <> nil);
  CheckTrue(pair.Key.Equals(a.Key));
  CheckTrue(pair.Value = a.Value);
end;

procedure TsgHashMapTest.TestInsert;
var
  i: Integer;
  pair, t, r: TsgPair<TVector, Integer>;
  a, b: TsgHashMap<TVector, Integer>.PPair;
begin
  for i := 0 to 10000 do
  begin
    // insert
    GenPair(i, pair);
    t := pair;
    a := Map.Insert(pair);
    CheckTrue(a <> nil);
    r.Key := a.Key;
    r.Value := a.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i);

    // find
    b := Map.Find(pair.Key);
    CheckTrue(b <> nil);
    r.Key := b.Key;
    r.Value := b.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i);
  end;
end;

procedure TsgHashMapTest.TestInsertOrUpdate;
var
  i: Integer;
  pair, t, r: TsgPair<TVector, Integer>;
  a, b: TsgHashMap<TVector, Integer>.PPair;
begin
  for i := 0 to 100 do
  begin
    // insert
    GenPair(i, pair);
    t := pair;
    a := Map.InsertOrAssign(pair);
    CheckTrue(a <> nil);
    r.Key := a.Key;
    r.Value := a.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i);

    // find
    b := Map.Find(pair.Key);
    CheckTrue(b <> nil);
    r.Key := b.Key;
    r.Value := b.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i);
  end;
  for i := 0 to 100 do
  begin
    // insert
    GenPair(i, pair);
    pair.Value := i + 100;
    t := pair;
    a := Map.InsertOrAssign(pair);
    CheckTrue(a <> nil);
    r.Key := a.Key;
    r.Value := a.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i + 100);
  end;
end;

procedure TsgHashMapTest.TestFind;
var
  i, j: Integer;
  r: TsgHashMap<TVector, Integer>.PPair;
  pair: THashMapPair;
begin
  TestInsert;
  i := 500;
  GenPair(i, pair);
  r := Map.Find(pair.key);
  CheckTrue(r <> nil);
  j := r.Value;
  CheckTrue(i = j);
end;

procedure TsgHashMapTest.TestPairIterator;
var
  i: Integer;
  pair, t, r: THashMapPair;
  a, p: TsgHashMap<TVector, Integer>.PPair;
  it: TsgHashMapIterator<TVector, Integer>;
  key: TVector;
  value: Integer;
begin
  for i := 0 to 10000 do
  begin
    GenPair(i, pair);
    t := pair;
    a := Map.Insert(pair);
    CheckTrue(a <> nil);
    r.Key := a.Key;
    r.Value := a.Value;
    CheckTrue(r.Key.Equals(t.Key));
    CheckTrue(r.Value = i);
  end;
  i := 0;
  it := Map.Begins;
  while it <> Map.Ends do
  begin
    p := it.GetPair;
    key := it.GetKey^;
    value := it.GetValue^;
    CheckTrue(key.Equals(p.Key));
    CheckTrue(value = p.Value);
    it.Next;
    Inc(i);
  end;
  CheckTrue(10001 = i);
end;

procedure TsgHashMapTest.TestKeyIterator;
var
  it: TIter;
  pair: THashMapPair;
  key: TVector;
  n: Integer;
begin
  CheckTrue(Map.Begins = Map.Ends); // empty table
  GenPair(7, pair);
  Map.Insert(pair);
  n := 0;
  it := Map.Begins;
  while it <> Map.Ends do
  begin
    key := it.GetKey^;
    CheckTrue(key.Equals(pair.Key));
    it.Next;
    Inc(n);
  end;
  CheckTrue(n = 1);
end;

procedure TsgHashMapTest.TestValuesIterator;
var
  it: TIter;
  pair: THashMapPair;
  value: Integer;
begin
  CheckTrue(Map.Begins = Map.Ends); // empty table
  GenPair(7, pair);
  Map.Insert(pair);
  it := Map.Begins;
  CheckTrue(it <> Map.Ends);
  value := it.GetValue^;
  CheckTrue(value = pair.Value);
  it.Next;
  CheckTrue(it = Map.Ends);
end;

procedure TsgHashMapTest.TestMaximumId;
var
  M: TsgHashMap<Integer, THashMapValue>;
  pair: TsgPair<Integer, THashMapValue>;
begin
  M := TsgHashMap<Integer, THashMapValue>.From(300, nil, nil);
  try
    CheckTrue(M.MaximumId = 0);
    pair.Key := 5;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 50;
    CheckTrue(M.AddAndAssignId(pair) = 1);
    CheckTrue(M.MaximumId = 1);
    pair.Key := 42;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 420;
    CheckTrue(M.AddAndAssignId(pair) = 2);
    CheckTrue(M.MaximumId = 2);
  finally
    M.Free;
  end;
end;

procedure TsgHashMapTest.TestAddAndAssignId;
var
  M: TsgHashMap<Integer, THashMapValue>;
  pair: TsgPair<Integer, THashMapValue>;
  r: TsgHashMap<Integer, THashMapValue>.PPair;
  id: Integer;
begin
  M := TsgHashMap<Integer, THashMapValue>.From(300, nil, nil);
  try
    pair.Key := 100;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 10;
    id := M.AddAndAssignId(pair);
    CheckTrue(id = 1);
    CheckTrue(pair.Key = 100);
    CheckTrue(pair.Value.e.h.v = 1);
    CheckTrue(M.Count = 1);
    r := M.Find(100);
    CheckTrue((r <> nil) and (r.Value.v = 10) and (r.Value.e.h.v = 1));

    pair.Key := 200;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 20;
    id := M.AddAndAssignId(pair);
    CheckTrue(id = 2);
    CheckTrue(pair.Key = 200);
    CheckTrue(pair.Value.e.h.v = 2);
    CheckTrue(M.Count = 2);
    r := M.Find(200);
    CheckTrue((r <> nil) and (r.Value.v = 20) and (r.Value.e.h.v = 2));
  finally
    M.Free;
  end;
end;

procedure TsgHashMapTest.TestAssign;
var
  Src, Dest, Empty: TsgHashMap<Integer, THashMapValue>;
  pair: TsgPair<Integer, THashMapValue>;
  r: TsgHashMap<Integer, THashMapValue>.PPair;
begin
  Src := TsgHashMap<Integer, THashMapValue>.From(300, nil, nil);
  Dest := TsgHashMap<Integer, THashMapValue>.From(300, nil, nil);
  Empty := TsgHashMap<Integer, THashMapValue>.From(300, nil, nil);
  try
    pair.Key := 10;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 100;
    Src.AddAndAssignId(pair);
    pair.Key := 20;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 200;
    Src.AddAndAssignId(pair);

    pair.Key := 99;
    pair.Value.e.tag := 0;
    pair.Value.e.h.v := 0;
    pair.Value.v := 999;
    Dest.Insert(pair);
    Dest.Assign(Src);
    CheckTrue(Dest.Count = 2);
    CheckTrue(Dest.MaximumId = 2);
    CheckTrue(Dest.Find(99) = nil);
    r := Dest.Find(10);
    CheckTrue((r <> nil) and (r.Value.v = 100) and (r.Value.e.h.v = 1));
    r := Dest.Find(20);
    CheckTrue((r <> nil) and (r.Value.v = 200) and (r.Value.e.h.v = 2));

    Dest.Assign(Dest);
    CheckTrue(Dest.Count = 2);
    CheckTrue(Dest.MaximumId = 2);

    Dest.Assign(Empty);
    CheckTrue(Dest.Count = 0);
    CheckTrue(Dest.MaximumId = 0);
  finally
    Empty.Free;
    Dest.Free;
    Src.Free;
  end;
end;

{$EndRegion}

{$Region 'TsgMapTest'}

procedure ClearNode(P: Pointer);
var
  Ptr: TsgMapIterator<TPerson, Integer>.PNode;
begin
  Ptr := TsgMapIterator<TPerson, Integer>.PNode(P);
  Ptr.k.Clear;
end;

procedure TsgMapTest.SetUp;
begin
  FMap := TsgMap<TPerson, Integer>.From(PersonCompare, ClearNode);
end;

procedure TsgMapTest.TearDown;
begin
  FMap.Free;
end;

procedure TsgMapTest.TestFind;
var
  i: Integer;
  it: TsgMapIterator<TPerson, Integer>;
  v: TsgMap<TPerson, Integer>.PItem;
  pair, r: TMapPair;
  person: TPerson;
begin
  for i := 1 to 50 do
  begin
    person.name := TPerson.GenName(i);
    pair.Key := person;
    pair.Value := i;
    FMap.Insert(pair);
    if i = 1 then
    begin
      v := FMap.Get(person);
      Check(v^ = 1);
      it := FMap.Find(person);
      CheckTrue(it <> FMap.Ends);
      r.Key := it.GetKey^;
      r.Value := it.GetValue^;
      CheckTrue(r.Key.name = person.name);
      CheckTrue(r.Value = 1);
    end;
  end;
  person.name := TPerson.GenName(20);
  it := FMap.Find(person);
  CheckTrue(it <> FMap.Ends);
  r.Key := it.GetKey^;
  r.Value := it.GetValue^;
  CheckTrue(r.Key.name = person.name);
  CheckTrue(r.Value = 20);
  it := FMap.Find(TPerson.From('lflghjf'));
  CheckTrue(it = FMap.Ends);
end;

procedure TsgMapTest.CheckNode(p: TsgMapIterator<TPerson, Integer>.PNode);
var
  r: TMapPair;
begin
  r := p.pair;
  Check(r.Value = nn);
  Inc(nn)
end;

procedure TsgMapTest.TestIterator;
var
  i: Integer;
  it: TsgMapIterator<TPerson, Integer>;
  pair, r: TMapPair;
  id: string;
begin
  for i := 1 to 50 do
  begin
    id := TPerson.GenName(i);
    pair.Key := TPerson.From(id);
    pair.Value := i;
    FMap.Insert(pair);
    nn := 1;
    FMap.Inorder(CheckNode);
  end;
  it := FMap.Begins;
  r.Key := it.GetKey^;
  r.Value := it.GetValue^;
  for i := 1 to 50 do
  begin
    it.Next;
    r.Key := it.GetKey^;
    r.Value := it.GetValue^;
    id := TPerson.GenName(i);
    CheckTrue(r.Key.name = id);
    CheckTrue(r.Value = i);
  end;
end;

{$EndRegion}

{$Region 'TsgSetTest'}

procedure ClearSetNode(P: Pointer);
var
  Ptr: TsgSetIterator<TPerson>.PNode;
begin
  Ptr := TsgSetIterator<TPerson>.PNode(P);
  Ptr.k.Clear;
end;

procedure TsgSetTest.SetUp;
begin
  FSet.Init(PersonCompare, ClearSetNode);
end;

procedure TsgSetTest.TearDown;
begin
  FSet.Free;
end;

procedure TsgSetTest.TestFind;
var
  i: Integer;
  it: TsgSetIterator<TPerson>;
  k, r: TPerson;
  id: string;
begin
  for i := 1 to 50 do
  begin
    k.name := TPerson.GenName(i);
    FSet.Insert(k);
  end;
  id := TPerson.GenName(20);
  it := FSet.Find(TPerson.From(id));
  CheckTrue(it <> FSet.Ends);
  r := it.GetKey^;
  CheckTrue(r.name = id);
  it := FSet.Find(TPerson.From('bviut'));
  CheckTrue(it = FSet.Ends);
end;

procedure TsgSetTest.CheckSetNode(p: TsgSetIterator<TPerson>.PNode);
var
  r: TPerson;
  id: string;
begin
  r := p.k;
  id := TPerson.GenName(snn);
  Check(r.name = id);
  Inc(snn)
end;

procedure TsgSetTest.TestIterator;
var
  i: Integer;
  it: TsgSetIterator<TPerson>;
  k, r: TPerson;
  id: string;
begin
  for i := 1 to 50 do
  begin
    id := TPerson.GenName(i);
    k := TPerson.From(id);
    FSet.Insert(k);
    snn := 1;
    FSet.Inorder(CheckSetNode);
  end;
  it := FSet.Begins;
  r := it.GetKey^;

  for i := 1 to 50 do
  begin
    it.Next;
    r := it.GetKey^;
    id := TPerson.GenName(i);
    CheckTrue(r.name = id);
  end;
end;

{$EndRegion}

{$Region 'TestTsgTaggedList'}

procedure TestTsgTaggedList.SetUp;
begin
  FsdList.Init(TTestRecord.GetMeta^);
end;

procedure TestTsgTaggedList.TearDown;
begin
  FsdList.Free;
end;

procedure TestTsgTaggedList.TestAdd;
var
  i, j: Integer;
  a, b: TTestRecord;
  p: PTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i + 1);
    a.e.tag := i;
    FsdList.Add(@a);
    CheckTrue(FsdList.Count = i);
    // считать и проверить содержимое
    b := FsdList.Items[i - 1]^;
    CheckTrue(b.v = i);
    CheckTrue(a.Equals(b));
    // проверить все ранее добавленные значения
    for j := 1 to i do
    begin
      a.Init(j, j + 1);
      a.e.tag := j;
      p := FsdList.Items[j - 1];
      CheckTrue(p <> nil);
      b := p^;
      CheckTrue(b.v = j);
      CheckTrue(a.Equals(b));
    end;
  end;
end;

procedure TestTsgTaggedList.TestDelete;
var
  v, r: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  v.Init(457, 1);
  FsdList.Add(@v);
  r := FsdList.Items[0]^;
  CheckTrue(r.Equals(v));
end;

procedure TestTsgTaggedList.TestInsert;
var
  i: Integer;
  v, r: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  for i := 0 to 9999 do
  begin
    v.Init(i, i);
    FsdList.Add(@v);
    r := FsdList.Items[i]^;
    CheckTrue(r.Equals(v));
    if i < 5 then continue;
    r := FsdList.Items[5]^;
    v.e.tag := 0;
    v.e.h.v := 5;
    v.v := 5;
    CheckTrue(r.Equals(v));
  end;
  CheckTrue(FsdList.Count = 10000);
  r := FsdList.Items[5]^;
  v.e.tag := 0;
  v.e.h.v := 5;
  v.v := 5;
  CheckTrue(r.Equals(v));
  v.e.tag := 123;
  v.e.h.v := 321;
  v.v := 789;
  FsdList.Insert(98, @v);
  CheckTrue(FsdList.Count = 10001);
  r := FsdList.Items[98]^;
  CheckTrue(r.Equals(v));
end;

procedure TestTsgTaggedList.TestAddToBeginning;
var
  i: Integer;
  v, r: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  for i := 0 to 1000 do
  begin
    v.Init(i, i);
    FsdList.Add(@v);
    if i < 5 then continue;
    r := FsdList.Items[5]^;
    v.e.tag := 0;
    v.e.h.v := 5;
    v.v := 5;
    CheckTrue(r.Equals(v));
  end;
  CheckTrue(FsdList.Count = 1001);
  r := FsdList.Items[500]^;
  v.e.tag := 0;
  v.e.h.v := 500;
  v.v := 500;
  CheckTrue(r.Equals(v));
  v.e.tag := 123;
  v.e.h.v := 32125;
  v.v := 789;
  FsdList.AddToBeginning(@v);
  CheckTrue(FsdList.Count = 1002);
  r := FsdList.Items[0]^;
  CheckTrue(r.Equals(v));
  r := FsdList.Items[FsdList.Count - 1]^;
  v.e.tag := 0;
  v.e.h.v := 1000;
  v.v := 1000;
  CheckTrue(r.Equals(v));
end;

procedure TestTsgTaggedList.TestClearTags;
var
  i, j, Cnt: Integer;
  v: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  Cnt := 100;
  for i := 0 to Cnt - 1 do
  begin
    v.Init(i, i);
    v.e.tag := Ord(Odd(i));
    FsdList.Add(@v);
  end;
  CheckTrue(FsdList.Count = Cnt);
  j := 0;
  for i := 0 to Cnt - 1 do
    if FsdList.Items[i].e.tag <> 0 then
      Inc(j);
  CheckTrue(j = Cnt div 2);
  FsdList.ClearTags;
  j := 0;
  for i := 0 to Cnt - 1 do
    if FsdList.Items[i].e.tag <> 0 then
      Inc(j);
  CheckTrue(j = 0);
end;

procedure TestTsgTaggedList.TestRemoveTagged;
var
  i, Cnt: Integer;
  v: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  Cnt := 1000;
  for i := 0 to Cnt - 1 do
  begin
    v.Init(i, i);
    v.e.tag := Ord(Odd(i));
    FsdList.Add(@v);
  end;
  CheckTrue(FsdList.Count = Cnt);
  FsdList.RemoveTagged;
  CheckTrue(FsdList.Count = Cnt div 2);
end;

procedure TestTsgTaggedList.TestSort;
const ItemsCount = 4000;
var
  i: Integer;
  a: TTestRecord;
begin
  for i := 1 to ItemsCount do
  begin
    a.Init(i, i);
    FsdList.Add(@a);
  end;
  CheckTrue(FsdList.Count = ItemsCount);
  FsdList.Reverse;
  FsdList.Sort(Compare);
  for i := 0 to ItemsCount - 1 do
  begin
    a := FsdList.Items[i]^;
    CheckTrue(a.v = i + 1);
  end;
end;

{$EndRegion}

{$Region 'TestTsgIdList'}

procedure TestTsgIdList.SetUp;
begin
  FsdList := TsgIdList<TTestRecord>.From(TTestRecord.GetMeta^, nil);
end;

procedure TestTsgIdList.TearDown;
begin
  FsdList.Free;
end;

procedure TestTsgIdList.TestAdd;
var
  Item: TTestRecord;
  r: PTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  Item.Init(234, 1);
  CheckTrue(Item.e.tag = 0);
  CheckTrue(Item.v = 234);
  FsdList.Add(@Item);
  CheckTrue(FsdList.Count = 1);
   // проверяем доступ к элементу списка
  r := FsdList.Items[0];
  CheckTrue(r.e.tag = 0);
  CheckTrue(r.e.h.v = 1);
  CheckTrue(r.v = 234);
end;

procedure TestTsgIdList.TestDelete;
var
  v, r: TTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  v.Init(457, 1);
  FsdList.Add(@v);
  r := FsdList.Items[0]^;
  CheckTrue(r.Equals(v));
end;

procedure TestTsgIdList.TestFindById;
var
  i: Cardinal;
  v: TTestRecord;
  r: PTestRecord;
  id, pid: TId;
  ok: Boolean;
begin
  CheckTrue(FsdList.Count = 0);
  v.Init(123456, 64321);
  FsdList.AddAndAssignId(@v);
  r := FsdList.FindById(1);
  CheckTrue((r <> nil) and (r.v = 123456));
  CheckTrue((r.e.h.v = 1) and (r.e.tag = 0));
  r := FsdList.Items[0];
  CheckTrue(r.e.tag = 0);
  CheckTrue(r.e.h.v = 1);
  CheckTrue(r.v = 123456);
  FsdList.Clear;
  for i := 0 to 1000 do
  begin
    v.Init(i, 0);
    FsdList.AddAndAssignId(@v);
    if i = 100 then
      id := v.e.h;
  end;
  r := FsdList.FindById(id.v);
  CheckTrue((r <> nil) and (r.v = 100) and (r.e.h.v = 101) and (r.e.tag = 0));

  for i := $8000000 to $8000000 + 1000 do
  begin
    v.Init(i, i);
    FsdList.Add(@v);
    if i = $8000000 + 500 then
      id := v.e.h;
  end;
  r := FsdList.FindById(id.v);
  CheckTrue((r <> nil) and (r.v = $8000000 + 500)
                       and (r.e.h.v = $8000000 + 500) and (r.e.tag = 0));

  for i := 0 to 500 do
  begin
    v.Init(i, 0);
    FsdList.AddAndAssignId(@v);
  end;

  for i := 2000 to 2500 do
  begin
    v.Init(0, i);
    FsdList.Add(@v);
  end;

  ok := False;
  try
    v.Init(0, 2000);
    FsdList.Add(@v);
  except
    ok := True;
  end;
  CheckTrue(ok);

  // проверить упорядоченность списка
  pid := FsdList.Items[0].e.h;
  for i := 1 to FsdList.Count - 1 do
  begin
    id := FsdList.Items[i].e.h;
    Check(id.v > pid.v, 'не упорядоченный список');
    pid := id;
  end;
end;

procedure TestTsgIdList.TestFindByIdNoOops;
var
  i: Integer;
  v: TTestRecord;
  r: PTestRecord;
  id: TId;
begin
  CheckTrue(FsdList.Count = 0);
  for i := 0 to 200 do
  begin
    v.Init(0, 0);
    FsdList.AddAndAssignId(@v);
    if i = 100 then
      id := v.e.h;
  end;
  r := FsdList.FindByIdNoOops(id.v);
  CheckTrue((r <> nil) and (r.e.h.v = 101));
  r := FsdList.FindByIdNoOops(300);
  CheckTrue(r = nil);
end;

procedure TestTsgIdList.TestRemoveById;
var
  i: Integer;
  v: TTestRecord;
  r: PTestRecord;
begin
  CheckTrue(FsdList.Count = 0);
  for i := 0 to 200 do
  begin
    v.Init(0, 0);
    FsdList.AddAndAssignId(@v);
  end;
  CheckTrue(FsdList.Count = 201);
  r := FsdList.FindByIdNoOops(101);
  CheckTrue(r <> nil);
  FsdList.RemoveById(101);
  CheckTrue(FsdList.Count = 200);
  r := FsdList.FindByIdNoOops(101);
  CheckTrue(r = nil);
end;

procedure TestTsgIdList.TestAssign;
var
  i: Integer;
  v: TTestRecord;
  a, b: PTestRecord;
  Dest: TsgIdList<TTestRecord>;
begin
  CheckTrue(FsdList.Count = 0);
  for i := 0 to 99 do
  begin
    v.Init(0, 0);
    FsdList.AddAndAssignId(@v);
  end;
  Dest := TsgIdList<TTestRecord>.From(TTestRecord.GetMeta^, nil);
  try
    Dest.Assign(FsdList);
    CheckTrue(FsdList.Count = 100);
    CheckTrue(Dest.Count = 100);
    for i := 0 to 99 do
    begin
      a := FsdList.Items[i];
      b := Dest.Items[i];
      CheckTrue(a.Equals(b^));
      CheckTrue(a.e.h.v = b.e.h.v);
    end;
  finally
    Dest.Free;
  end;
end;

{$EndRegion}

{$Region 'TestTsgIdMap'}

var
  FreedRecords: Integer;

procedure FreeTestRecord(ptr: Pointer);
var
  p: PTestRecord;
begin
  p := PTestRecord(ptr);
  Inc(FreedRecords);
  p^ := Default(TTestRecord);
end;

procedure TestTsgIdMap.SetUp;
begin
  FMap := TsgIdMap<TTestRecord>.From(nil);
end;

procedure TestTsgIdMap.TearDown;
begin
  FMap.Free;
end;

procedure TestTsgIdMap.CheckNode(
  p: TsgMapIterator<Cardinal, TTestRecord>.PNode);
begin
  CheckTrue(FIndex < Length(FExpected));
  CheckTrue(p.k = FExpected[FIndex]);
  Inc(FIndex);
end;

procedure TestTsgIdMap.TestAdd;
var
  p, r: PTestRecord;
begin
  p := FMap.Add(10);
  CheckTrue(p <> nil);
  CheckTrue(p.e.tag = 0);
  CheckTrue(p.e.h.v = 0);
  CheckTrue(p.v = 0);
  CheckTrue(p.s = '');
  p.Init(123, 10);
  p.s := 'ten';
  r := FMap.Get(10);
  CheckTrue(r = p);
  CheckTrue((r.v = 123) and (r.e.h.v = 10) and (r.s = 'ten'));
  CheckTrue(FMap.Get(11) = nil);
  CheckTrue(FMap.Items[10]^.v = 123);
end;

procedure TestTsgIdMap.TestAddExisting;
var
  p, q: PTestRecord;
begin
  p := FMap.Add(7);
  p.Init(42, 7);
  q := FMap.Add(7);
  CheckTrue(q = p);
  CheckTrue(q.v = 42);
  CheckTrue(FMap.Map.Count(7) = 1);
end;

procedure TestTsgIdMap.TestPut;
var
  v: TTestRecord;
  r: PTestRecord;
begin
  v.Init(100, 5);
  v.e.tag := 7;
  v.s := 'five';
  FMap.Put(5, @v);
  r := FMap.Get(5);
  CheckTrue(r <> nil);
  CheckTrue(r <> @v);
  CheckTrue(r.Equals(v));
  v.Init(200, 5);
  v.e.tag := 9;
  v.s := 'updated';
  FMap.Put(5, @v);
  r := FMap.Get(5);
  CheckTrue(r <> nil);
  CheckTrue(r.Equals(v));
  CheckTrue(FMap.Map.Count(5) = 1);
end;

procedure TestTsgIdMap.TestItems;
var
  v: TTestRecord;
  r: PTestRecord;
begin
  v.Init(77, 3);
  v.e.tag := 1;
  v.s := 'item';
  FMap.Items[3] := @v;
  r := FMap.Items[3];
  CheckTrue(r <> nil);
  CheckTrue(r.Equals(v));
  v.Init(88, 3);
  v.e.tag := 2;
  v.s := 'item2';
  FMap.Items[3] := @v;
  r := FMap.Items[3];
  CheckTrue(r <> nil);
  CheckTrue(r.Equals(v));
  CheckTrue(FMap.Items[4] = nil);
end;

procedure TestTsgIdMap.TestClear;
var
  p: PTestRecord;
begin
  p := FMap.Add(1);
  p.Init(10, 1);
  p.s := 'a';
  p := FMap.Add(2);
  p.Init(20, 2);
  p.s := 'b';
  FMap.Clear;
  CheckTrue(FMap.Get(1) = nil);
  CheckTrue(FMap.Get(2) = nil);
  CheckTrue(FMap.Map.Count(1) = 0);
  p := FMap.Add(3);
  p.Init(30, 3);
  CheckTrue(FMap.Get(3) = p);
  CheckTrue(FMap.Get(3).v = 30);
end;

procedure TestTsgIdMap.TestOrder;
const
  ids: array [0..6] of Cardinal = (5, 1, 4, 2, 3, 100, 50);
  expected: array [0..6] of Cardinal = (1, 2, 3, 4, 5, 50, 100);
var
  i: Integer;
  p: PTestRecord;
begin
  for i := 0 to High(ids) do
  begin
    p := FMap.Add(ids[i]);
    p.Init(ids[i], ids[i]);
  end;
  SetLength(FExpected, Length(expected));
  for i := 0 to High(expected) do
    FExpected[i] := expected[i];
  FIndex := 0;
  FMap.Map.Inorder(CheckNode);
  CheckTrue(FIndex = Length(FExpected));
end;

procedure TestTsgIdMap.TestOnFree;
var
  Map: TsgIdMap<TTestRecord>;
  p: PTestRecord;
  i: Integer;
begin
  FreedRecords := 0;
  Map := TsgIdMap<TTestRecord>.From(FreeTestRecord);
  for i := 1 to 3 do
  begin
    p := Map.Add(i);
    p.Init(i * 10, i);
    p.s := 'x';
  end;
  Map.Clear;
  CheckTrue(FreedRecords = 3);
  CheckTrue(Map.Get(1) = nil);
  for i := 4 to 5 do
  begin
    p := Map.Add(i);
    p.Init(i * 10, i);
  end;
  Map.Free;
  CheckTrue(FreedRecords = 5);
end;

{$EndRegion}

{$Region 'TVector'}

constructor TVector.From(x, y, z: Double);
begin
  Self.x := x;
  Self.y := y;
  Self.z := z;
end;

function TVector.Plus(const v: TVector): TVector;
begin
  Result.x := x + v.x;
  Result.y := y + v.y;
  Result.z := z + v.z;
end;

function TVector.MagSquared: Double;
begin
  Result := x * x + y * y + z * z;
end;

function TVector.Minus(const v: TVector): TVector;
begin
  Result.x := x - v.x;
  Result.y := y - v.y;
  Result.z := z - v.z;
end;

function TVector.Equals(const v: TVector; tol: Double): Boolean;
var
  dv: TVector;
begin
  dv := Self.Minus(v);
  if Abs(dv.x) > tol then exit(False);
  if Abs(dv.y) > tol then exit(False);
  if Abs(dv.z) > tol then exit(False);
  Result := dv.MagSquared < Sqr(tol);
end;

function TVector.Hash: NativeInt;
const
  Eps = LengthEps * 4;
var
  Size, xs, ys, zs: NativeInt;
begin
  Size := Trunc(Power(High(NativeInt), 1.0 / 3.0)) - 1;
  xs := Trunc(FMod(Abs(x) / Eps, Size));
  ys := Trunc(FMod(Abs(y) / Eps, Size));
  zs := Trunc(FMod(Abs(z) / Eps, Size));
  Result := (zs * Size + ys) * Size + xs;
end;

{$EndRegion}

{$Region 'TIntId'}

procedure TIntId.SetId(const id: Integer);
begin
  FId := id;
end;

destructor TIntId.Destroy;
begin
  FId := Maxint;
  inherited;
end;

function TIntId.GetId: Integer;
begin
  Result := FId;
end;

{$EndRegion}

{$Region 'TModelArenaTest'}

procedure TModelArenaTest.SetUp;
begin
  inherited;
  TempPool.Init(1024 * 1024);
  ModelPool.Init(1024 * 1024);
  TempArena.Init(@TempPool);
  ModelArena.Init(@ModelPool);
end;

procedure TModelArenaTest.TearDown;
begin
  TempArena.Free;
  ModelArena.Free;
  TempPool.Free;
  ModelPool.Free;
  inherited;
end;

procedure TModelArenaTest.TestTempResetKeepsModel;
var
  ht, hm: TRunHandle;
  pt, pm: PByte;
  i: Integer;
begin
  meta.Init<Integer>;
  ht := TempArena.AllocRun(@meta, 16);
  hm := ModelArena.AllocRun(@meta, 16);
  pt := PByte(TempArena.GetRun(ht).Base);
  pm := PByte(ModelArena.GetRun(hm).Base);
  for i := 0 to 15 do
    PInteger(NativeUInt(pt) + i * SizeOf(Integer))^ := i + 100;
  for i := 0 to 15 do
    TempArena.CopyValue(PByte(NativeUInt(pt) + i * SizeOf(Integer)),
      PByte(NativeUInt(pm) + i * SizeOf(Integer)), @meta);
  TempArena.Reset;
  for i := 0 to 15 do
    CheckTrue(PInteger(NativeUInt(pm) + i * SizeOf(Integer))^ = i + 100);
end;

procedure TModelArenaTest.TestValueCopy;
var
  ht, hm: TRunHandle;
  pt, pm: Pointer;
  s: string;
begin
  meta.Init<string>;
  ht := TempArena.AllocRun(@meta, 16);
  hm := ModelArena.AllocRun(@meta, 16);
  pt := TempArena.GetRun(ht).Base;
  pm := ModelArena.GetRun(hm).Base;
  s := 'value';
  meta.AssignItem(@meta, pt, @s);
  TempArena.CopyValue(pt, pm, @meta);
  TempArena.Reset;
  CheckTrue(PString(pm)^ = 'value');
end;

{$EndRegion}

{$Region 'TArenaTest'}

var
  ArenaFreeCount: Integer;

procedure CountFree(P: Pointer);
begin
  Inc(ArenaFreeCount);
end;

procedure TArenaTest.SetUp;
begin
  inherited;
  Pool.Init(1024 * 1024);
  Arena.Init(@Pool);
end;

procedure TArenaTest.TearDown;
begin
  Arena.Free;
  Pool.Free;
  inherited;
end;

procedure TArenaTest.TestAllocRun;
var
  h1, h2: TRunHandle;
  r1, r2: TRun;
begin
  meta.Init<Integer>;
  h1 := Arena.AllocRun(@meta, 256);
  h2 := Arena.AllocRun(@meta, 256);
  r1 := Arena.GetRun(h1);
  r2 := Arena.GetRun(h2);
  CheckTrue(r1.Base <> nil);
  CheckTrue(r2.Base <> nil);
  CheckTrue(r1.Base <> r2.Base);
  CheckTrue(r1.Slots = 256);
  CheckTrue(r1.Occupied = 0);
  CheckTrue(r1.Meta.ItemSize = SizeOf(Integer));
  CheckTrue(r2.Meta.ItemSize = SizeOf(Integer));
end;

procedure TArenaTest.TestPointerStableAcrossRuns;
var
  p1: Pointer;
  h: TRunHandle;
  i: Integer;
begin
  meta.Init<Integer>;
  h := Arena.AllocRun(@meta, 256);
  p1 := Arena.GetRun(h).Base;
  for i := 1 to 9 do
    Arena.AllocRun(@meta, 256);
  CheckTrue(Arena.GetRun(h).Base = p1);
end;

procedure TArenaTest.TestResetManaged;
var
  h: TRunHandle;
  r: TRun;
  s: string;
  i: Integer;
begin
  meta.Init<string>;
  h := Arena.AllocRun(@meta, 256);
  r := Arena.GetRun(h);
  for i := 0 to 3 do
  begin
    s := 'value' + IntToStr(i);
    meta.AssignItem(@meta, PByte(r.Base) + i * SizeOf(string), @s);
  end;
  Arena.SetOccupied(h, 4);
  Arena.Reset;
  CheckTrue(Arena.RunCount = 0);
  CheckTrue(s = 'value3');
end;

procedure TArenaTest.TestPoolReuse;
var
  p1, p2: Pointer;
begin
  p1 := Pool.Acquire(64);
  CheckTrue(p1 <> nil);
  Pool.Release(p1);
  p2 := Pool.Acquire(64);
  CheckTrue(p1 = p2);
end;

procedure TArenaTest.TestResetCallsOnFree;
var
  h: TRunHandle;
begin
  ArenaFreeCount := 0;
  meta.Init<Integer>(CountFree);
  h := Arena.AllocRun(@meta, 256);
  Arena.SetOccupied(h, 1);
  Arena.Reset;
  CheckTrue(ArenaFreeCount = 1);
end;

procedure TArenaTest.TestResetAfterMetaScope;

  procedure Fill;
  var
    m: TsgItemMeta;
    h: TRunHandle;
    r: TRun;
    s: string;
  begin
    m.Init<string>;
    h := Arena.AllocRun(@m, 16);
    r := Arena.GetRun(h);
    s := 'scoped';
    m.AssignItem(@m, r.Base, @s);
    Arena.SetOccupied(h, 1);
  end;

begin
  Fill;
  Arena.Reset;
  CheckTrue(Arena.RunCount = 0);
end;

{$EndRegion}

initialization

  // Obsolete allocator/handle-manager suites are kept in the source for reference
  // but are no longer part of the active arena-based test set.
  // Oz.SGL.Heap
  RegisterTest(TArenaTest.Suite);
  RegisterTest(TModelArenaTest.Suite);
  RegisterTest(TsgItemTest.Suite);
  RegisterTest(THeapPoolTest.Suite);
  RegisterTest(TUnbrokenRegionTest.Suite);
  RegisterTest(TSegmentedRegionTest.Suite);
  RegisterTest(TestTSharedRegion.Suite);
  RegisterTest(TestTsgArray.Suite);
  RegisterTest(TSysCtxTest.Suite);

  // Oz.SGL.Collections
  RegisterTest(TsgTupleMetaTest.Suite);
  RegisterTest(TsgTupleTest.Suite);
  RegisterTest(TsgForwardListTest.Suite);
  RegisterTest(TestTsgList.Suite);
  RegisterTest(TsgLinkedListTest.Suite);
  RegisterTest(TSplayTreeTest.Suite);
  RegisterTest(TsgHasherTest.Suite);
  RegisterTest(TsgHashMapTest.Suite);
  RegisterTest(TsgRecordListTest.Suite);
  RegisterTest(TsgMapTest.Suite);
  RegisterTest(TsgSetTest.Suite);
  RegisterTest(TestTsgTaggedList.Suite);
  RegisterTest(TestTsgIdList.Suite);
  RegisterTest(TestTsgIdMap.Suite);

end.

