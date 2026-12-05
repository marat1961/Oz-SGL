(* Standard Generic Library (SGL) for Pascal
 * Copyright (c) 2020, 2023 Marat Shaimardanov
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 *)

unit Oz.SGL.Heap;

interface

uses
  System.SysUtils, System.Math, System.SyncObjs;

{$T+}
{$POINTERMATH Off}

{$Region 'Forward declarations'}

type
  TCompareProc = function(const A, B): Integer;
  TFreeProc = procedure(p: Pointer);
  TEqualsFunc = function(a, b: Pointer): Boolean;
  THashProc = function(const key: PByte): Cardinal;
  TPredicateFunc = function(const p: Pointer): Boolean;

{$EndRegion}

{$Region 'EsgError'}

  EsgError = class(Exception)
  const
    NotImplemented = 0;
    InvalidParameters = 1;
    ListIndexError = 2;
    ListCountError = 3;
    CapacityError = 4;
    IncompatibleDataType = 5;
    NotEnoughMemory = 6;
    InvalidSize = 7;
    InvalidPointer = 8;
    ErrorMax = 8;
  private type
    TErrorMessages = array [0..ErrorMax] of string;
  private const
    ErrorMessages: TErrorMessages = (
      'Not implemented',
      'Invalid parameters',
      'List index error (%d)',
      'List count error (%d)',
      'List capacity error (%d)',
      'Incompatible data type',
      'Not enough memory',
      'Alloc: Invalid Size',
      'Dealloc: Invalid Pointer');
  public
    constructor Create(ErrNo: Integer); overload;
    constructor Create(ErrNo, IntParam: Integer); overload;
  end;

{$EndRegion}

{$Region 'TsgMemoryManager: Memory manager'}

  PsgFreeBlock = ^TsgFreeBlock;
  TsgFreeBlock = record
    Next: PsgFreeBlock;
    Size: NativeUInt;
  end;

  TsgMemoryManager = packed record
  const
    MinSize = sizeof(TsgFreeBlock);
  var
    Avail: PsgFreeBlock;
    Heap: Pointer;
    TopMemory: Pointer;
  public
    // Round the requested size up to the allocation unit
    class function BlockSize(Size: NativeUInt): NativeUInt; static;
    procedure Init(Heap: Pointer; HeapSize: NativeUInt);
    // Allocate memory and return a pointer (nil for not enough memory)
    function Alloc(Size: NativeUInt): Pointer;
    // Return memory to heap
    procedure FreeMem(Ptr: Pointer; Size: NativeUInt);
    // Return memory to the heap with parameter validation
    procedure Dealloc(Ptr: Pointer; Size: NativeUInt);
    // Reallocate memory
    function Realloc(Ptr: Pointer; OldSize, Size: NativeUInt): Pointer;
  end;

{$EndRegion}

{$Region 'TsgItemMeta: Metadata for item of some type'}

  // Action to remove an element from the collection
  TRemoveAction = (
    HoldValue = 0,  // Hold the item value
    Clear = 1,      // Clear the item value
    Reuse = 2,      // Clear the item value and allow reuse
    Other = 3);     // Reserved

  // packed collection flags
  hMeta = packed record
  private const
    Seed: Word = 25117;
    function GetTypeKind: System.TTypeKind;
    function GetManagedType: Boolean;
    function GetHasWeakRef: Boolean;
    function GetSegmented: Boolean;
    procedure SetSegmented(const Value: Boolean);
    function GetRangeCheck: Boolean;
    procedure SetRangeCheck(const Value: Boolean);
    function GetNotification: Boolean;
    procedure SetNotification(const Value: Boolean);
    function GetOwnedObject: Boolean;
    procedure SetOwnedObject(const Value: Boolean);
    function GetRemoveAction: TRemoveAction;
    procedure SetRemoveAction(const Value: TRemoveAction);
  public
    constructor From(TypeKind: System.TTypeKind; ManagedType, HasWeakRef: Boolean);
    function Valid: Boolean; inline;
    // property
    property TypeKind: System.TTypeKind read GetTypeKind;
    // Has managed type
    property ManagedType: Boolean read GetManagedType;
    // Has weak reference
    property HasWeakRef: Boolean read GetHasWeakRef;
    property Segmented: Boolean read GetSegmented write SetSegmented;
    property RangeCheck: Boolean read GetRangeCheck write SetRangeCheck;
    property Notification: Boolean read GetNotification write SetNotification;
    property OwnedObject: Boolean read GetOwnedObject write SetOwnedObject;
    property RemoveAction: TRemoveAction read GetRemoveAction write SetRemoveAction;
  case Integer of
    0: (
      v: Integer);
    1: (
      MetaFlags: Byte;
      RegionFlags: Byte;
      SeedValue: Word);
  end;

  TRegionFlag = (
    rfSegmented,
    rfRangeCheck,
    rfNotification,
    rfOwnedObject);
  TRegionFlagSet = set of TRegionFlag;

  PsgItemMeta = ^TsgItemMeta;
  TFreeItem = procedure(meta: PsgItemMeta; p: Pointer);
  TAssignProc = procedure(meta: PsgItemMeta; Dest, Value: Pointer);

  TItemSize = 0..Integer.MaxValue;
  TsgItemMeta = record
  var
    TypeInfo: Pointer;
    ItemSize: TItemSize;
    h: hMeta;
    OnFree: TFreeProc;
    FreeItem: TFreeItem;
    AssignItem: TAssignProc;
  strict private
    procedure InitMethods;
  public
    procedure Init<T>(OnFree: TFreeProc = nil); overload;
    procedure Init<T>(Flags: TRegionFlagSet; RemoveAction: TRemoveAction;
      OnFree: TFreeProc = nil); overload;
  end;
  PPsgItemMeta = ^PsgItemMeta;

{$EndRegion}

{$Region 'TSegmentPool and TArena: Bump-pointer arenas'}

  TSegmentPool = record
  private
    FBlockSize: NativeUInt;
    FFree: Pointer;
  public
    procedure Init(BlockSize: NativeUInt);
    function Acquire(Size: NativeUInt): Pointer;
    procedure Release(P: Pointer);
    procedure Free;
    property BlockSize: NativeUInt read FBlockSize;
  end;
  PSegmentPool = ^TSegmentPool;

  TRun = record
    Base: Pointer;
    Slots: Integer;
    Occupied: Integer;
    // Copy metadata: the original record may be gone when the arena is reset.
    Meta: TsgItemMeta;
  end;
  PRun = ^TRun;
  TRunHandle = Integer;

  TArena = record
  private
    FPool: PSegmentPool;
    FRuns: array of TRun;
    FBlocks: array of Pointer;
    FCur: PByte;
    FLimit: PByte;
    procedure NewBlock(Need: NativeUInt);
  public
    procedure Init(Pool: PSegmentPool);
    function AllocRun(Meta: PsgItemMeta; Slots: Integer): TRunHandle;
    function GetRun(Handle: TRunHandle): TRun;
    procedure CopyValue(Src, Dst: Pointer; Meta: PsgItemMeta);
    procedure SetOccupied(Handle: TRunHandle; Count: Integer);
    function RunCount: Integer;
    procedure Reset;
    procedure Free;
  end;
  PArena = ^TArena;

{$EndRegion}

{$Region 'TsgMeta: unified metadata'}

{ We need a structure to store information for some type (metadata).
  Type (TypeInfo)
  Size
  Methods used to implement collections such as:
    Purge
    Assignment
    Value exchange
    Value comparison
    Hash generation
    Popular Serialization Methods
}
  TsgMeta = record
  private
    TypeInfo: Pointer;
    ItemSize: Integer;
    h: hMeta;
    FreeItem: TFreeItem;
    AssignItem: TAssignProc;
  strict private
    procedure InitMethods;
  public
    procedure Init<T>(FreeItem: TFreeItem);
  end;
  PsgMeta = ^TsgMeta;

{$EndRegion}

{$Region 'TMemSegment: Memory segment'}

// Right now the memory is being freed in the memory region.
// It makes sense to add the necessary information to the memory region
// in the form of metadata on the tuple.
// Then it would be easy enough to implement a universal memory release method.

  PMemSegment = ^TMemSegment;
  TMemSegment = record
  private
    Next: PMemSegment;  // Next segment
    TopMem: PByte;      // Reference to top memory
    FreePtr: PByte;     // Reference to free memory
    procedure CheckPointer(Ptr: Pointer);
    procedure Init(HeapSize: NativeUInt);
  public
    class procedure NewSegment(var s: PMemSegment; HeapSize: NativeUInt); static;
    class procedure IncreaseHeapSize(var s: PMemSegment; NewHeapSize: NativeUInt); static;
    // Allocate a piece of memory of the specified size
    function Occupy(Size: NativeUInt): Pointer;
    // Return a reference to the beginning of the heap
    function GetHeapRef: PByte; inline;
    // Return the size of free memory
    function GetFreeSize: NativeUInt; inline;
    // Return the size of the memory segment
    function GetHeapSize: NativeUInt; inline;
    // Return the occupied size:
    function GetOccupiedSize: NativeUInt; inline;
  end;

{$EndRegion}

{$Region 'TMemoryRegion: Typed memory region'}

  TBlockSize = 0..Integer.MaxValue;
  PMemoryRegion = ^TMemoryRegion;
  TMemoryRegion = record
  type
    TSwapProc = procedure(A, B: Pointer) of object;
  private
    FArena: PArena;
    FRuns: array of TRunHandle;
    BlockSize: TBlockSize;
    FCapacity: Integer;
    FCount: Integer;
    FMeta: TsgItemMeta;
    FTemporary: Pointer;
    // procedural types
    FSwapItems: TSwapProc;
    FCompareItems: TCompareProc;
    function AllocSlots(N: Integer): Pointer;
    procedure GrowHeap(NewCount: Integer);
    function Grow(NewCount: Integer): Integer;
    procedure FreeItems;
    function Valid: Boolean; inline;
    function GetMeta: PsgItemMeta;
  public
    // Segmented region provides immutable pointer addresses
    procedure Init(Meta: PsgItemMeta; BlockSize: TBlockSize);
    // Free the region
    procedure Free;
    // Erases all elements from the memory region.
    procedure Clear;
    // Increase capacity
    function IncreaseCapacity(NewCount: Integer): Pointer;
    // Increase capacity and allocate
    function IncreaseAndAlloc(NewCount: Integer): Pointer;
    // Mark a slot as occupied for managed-field finalisation
    procedure OccupyIndex(Index: Integer);
    procedure SetCount(NewCount: Integer);
    procedure UseModelArena;
    // Allocate memory of a specified size and return its pointer
    function Alloc(Size: Integer): Pointer;
    // Get a pointer to an element of an array of the specified type
    function GetItemPtr(Index: Integer): Pointer; inline;
    // Raw pointer to the first run; valid only while there is one run
    function GetItems: PByte;
    function RunCount: Integer;
    // Return a temporary variable
    function GetTemporary: Pointer;
    // propeties
    property Meta: PsgItemMeta read GetMeta;
    property Capacity: Integer read FCapacity;
    property ItemSize: TItemSize read FMeta.ItemSize;
    // item methods
    property FreeItem: TFreeItem read FMeta.FreeItem;
    property AssignItem: TAssignProc read FMeta.AssignItem;
    property SwapItems: TSwapProc read FSwapItems;
    property CompareItems: TCompareProc read FCompareItems;
  end;

{$EndRegion}

{$Region 'TUnbrokenRegion: Unbroken typed memory region for an array'}

  PUnbrokenRegion = ^TUnbrokenRegion;
  TUnbrokenRegion = record
  private
    FRegion: TMemoryRegion;
    function GetRegion: PMemoryRegion; inline;
    function GetMeta: PsgItemMeta; inline;
  public
    procedure Init(Meta: PsgItemMeta; BlockSize: Cardinal = 8192);
    procedure InitByCount(Meta: PsgItemMeta; Count: Cardinal);
    // Free the region
    procedure Free; inline;
    // Erases all elements from the memory region.
    procedure Clear; inline;
    // Add an empty element
    function AddItem: PByte;
    // Insert an empty element
    procedure Insert(Index: Integer; const Value);
    // Delete element
    procedure Delete(Index: Integer);
    // Return number of elements
    function GetCount: Integer; inline;
    // Set number of elements
    procedure SetCount(NewCount: Integer);
    // Get a pointer to items
    function GetItems: PByte; inline;
    // Get a pointer to an element of an array of the specified type
    function GetItemPtr(Index: Integer): Pointer;
    // Increment pointer to an element
    function NextItem(Item: Pointer): Pointer;
    // Copy items from region
    procedure CopyFrom(const Region: PUnbrokenRegion; Index, Cnt: Integer);
    // Assign element
    procedure AssignItem(Dest, Src: Pointer);
    function RunCount: Integer;
    // Exchange elements
    procedure Exchange(Index1, Index2: Integer);
    // Propeties
    property Region: PMemoryRegion read GetRegion;
    property Meta: PsgItemMeta read GetMeta;
    property Capacity: Integer read FRegion.FCapacity;
    property Count: Integer read FRegion.FCount write SetCount;
    property ItemSize: TItemSize read FRegion.FMeta.ItemSize;
  end;

{$EndRegion}

{$Region 'TSegmentedRegion: Segmented typed region'}

  PSegmentedRegion = ^TSegmentedRegion;
  TSegmentedRegion = record
  private
    FRegion: TMemoryRegion;
    function GetMeta: PsgItemMeta; inline;
    function GetRegion: PMemoryRegion; inline;
    function GetCapacity: Integer;
    function GetCount: Integer;
  public
    procedure Init(Meta: PsgItemMeta; BlockSize: Cardinal);
    // Free the region
    procedure Free; inline;
    // Add item
    function AddItem: Pointer;
    // Dispose count items
    procedure Dispose(Items: Pointer; Count: Cardinal);
    // Assign
    procedure AssignItem(Dest, Src: Pointer);
    // Get a pointer to an element of an array of the specified type
    function GetItemPtr(Index: Integer): Pointer;
    // Propeties
    property Region: PMemoryRegion read GetRegion;
    // metadata
    property Meta: PsgItemMeta read GetMeta;
    // capacity
    property Capacity: Integer read GetCapacity;
    // number of elements
    property Count: Integer read GetCount;
    // item size
    property ItemSize: TItemSize read FRegion.FMeta.ItemSize;
  end;

{$EndRegion}

{$Region 'TsgItem: structure for a collection item of some type'}

  TsgItem = record
  private
    Ptr: Pointer;
    Region: PMemoryRegion;
  public
    procedure Init<T>(const Region: TMemoryRegion; var Value: T);
    procedure Assign(const Value);
    procedure Free;
  end;
  PsgItem = ^TsgItem;

{$EndRegion}

{$Region 'THeapPool: Memory Pool'}

  // List item
  PRegionItem = ^TRegionItem;

  TRegionItem = record
    r: TMemoryRegion;
    Next: PRegionItem;
  end;

  // List of memory regions
  TRegionItems = record
    root: PRegionItem;
    procedure Init; inline;
    // Add region
    procedure Add(p: PRegionItem);
    // Remove from the list
    function Remove: PRegionItem;
    // List is empty
    function Empty: Boolean; inline;
  end;

  THeapPool = class
  strict private
    FRegions: PMemoryRegion;
    FRealesed: TRegionItems;
    FBlockSize: Word;
    // Occupy region
    function FindOrCreateRegion(Meta: PsgItemMeta): PMemoryRegion;
  public
    constructor Create(BlockSize: Word = 8 * 1024);
    destructor Destroy; override;
    // Create a continuous region (e.g. memory for arrays)
    function CreateUnbrokenRegion(Meta: PsgItemMeta): PUnbrokenRegion;
    // Create a segmented region (for elements with a fixed address)
    function CreateRegion(Meta: PsgItemMeta): PSegmentedRegion;
    // Release the region
    procedure Release(r: PMemoryRegion);
  end;

{$EndRegion}

{$Region 'TsgContext: Processing context'}

  TsgContext = class
  private class var
    FPointerMeta: TsgItemMeta;
    FMemoryRegionMeta: TsgItemMeta;
  private
    function GetHeapPool: THeapPool;
  protected
    FHeapPool: THeapPool;
  public
    constructor Create;
    destructor Destroy; override;
    // Create a continuous region (e.g. memory for arrays)
    function CreateUnbrokenRegion(Meta: PsgItemMeta): PUnbrokenRegion; inline;
    // Create a segmented region (for elements with a fixed address)
    function CreateRegion(Meta: PsgItemMeta): PSegmentedRegion; inline;
    // Release the region
    procedure Release(r: PMemoryRegion); inline;
    // Temporary arena (reset each processing cycle)
    function TempArena: PArena;
    // Persistent model arena
    function ModelArena: PArena;
    // End of a processing cycle: recycle all temporary runs
    procedure ResetTempArena;
    // Clear main memory pool
    procedure ClearHeapPool;

    // Metadata for standard types
    class procedure InitMetadata;
    class property PointerMeta: TsgItemMeta read FPointerMeta;
    class property MemoryRegionMeta: TsgItemMeta read FMemoryRegionMeta;

    // Main memory pool
    property Pool: THeapPool read GetHeapPool;
  end;

{$EndRegion}

{$Region 'Subroutines'}

// Check the index entry into the range [0...Count - 1].
procedure CheckIndex(Index, Count: Integer); inline;
// if not ok raise error
procedure Check(ok: Boolean; const Msg: string = '');
// raise fatal error
procedure FatalError(const Msg: string);

{$EndRegion}

implementation

var
  GArenaPool: TSegmentPool;
  GArena: TArena;
  GArenaModelPool: TSegmentPool;
  GArenaModel: TArena;

type
  PBytes = ^TBytes;
  PInterface = ^IInterface;

{$Region 'Subroutines'}

procedure CheckIndex(Index, Count: Integer); inline;
begin
  if Cardinal(Index) >= Cardinal(Count) then
    raise EsgError.Create(EsgError.ListIndexError, Index);
end;

procedure Check(ok: Boolean; const Msg: string = '');
begin
  if ok then
    exit;
  if Msg = '' then
    raise EsgError.Create('Check error')
  else
    raise EsgError.Create(Msg);
end;

procedure FatalError(const Msg: string);
begin
  raise EsgError.Create(Msg);
end;

{$EndRegion}

{$Region 'EsgError'}

constructor EsgError.Create(ErrNo: Integer);
var
  Msg: string;
begin
  if InRange(ErrNo, 0, ErrorMax) then
    Msg := ErrorMessages[ErrNo]
  else
    Msg := 'Error: ' + IntToStr(ErrNo);
  Create(Msg);
end;

constructor EsgError.Create(ErrNo, IntParam: Integer);
var
  Msg: string;
begin
  if InRange(ErrNo, 0, ErrorMax) then
    Msg := ErrorMessages[ErrNo]
  else
    Msg := 'Error: ' + IntToStr(ErrNo);
  CreateFmt(Msg, [IntParam]);
end;

{$EndRegion}

{$Region 'hMeta'}

constructor hMeta.From(TypeKind: System.TTypeKind; ManagedType, HasWeakRef: Boolean);
var
  b: Integer;
begin
  b := Seed shl 9;
  if HasWeakRef then b := b or 1;
  b := b shl 1;
  if ManagedType then b := b or 1;
  b := b shl 6;
  b := b + Ord(TypeKind) and $1F;
  v := b;
end;

function hMeta.Valid: Boolean;
begin
  Result := SeedValue = Seed;
end;

function hMeta.GetTypeKind: System.TTypeKind;
begin
  Result := System.TTypeKind(MetaFlags and $1F);
end;

function hMeta.GetManagedType: Boolean;
begin
  Result := False;
  if v and $40 <> 0 then
    Result := True;
end;

function hMeta.GetHasWeakRef: Boolean;
begin
  Result := False;
  if v and $80 <> 0 then
    Result := True;
end;

function hMeta.GetSegmented: Boolean;
begin
  Result := False;
  if v and $8000 <> 0 then
    Result := True;
end;

procedure hMeta.SetSegmented(const Value: Boolean);
begin
  if Value then
    v := v or $8000
  else
    v := v and not $8000;
end;

function hMeta.GetRangeCheck: Boolean;
begin
  Result := False;
  if v and $100 <> 0 then
    Result := True;
end;

procedure hMeta.SetRangeCheck(const Value: Boolean);
begin
  if Value then
    v := v or $100
  else
    v := v and not $100;
end;

function hMeta.GetNotification: Boolean;
begin
  Result := False;
  if v and $200 <> 0 then
    Result := True;
end;

procedure hMeta.SetNotification(const Value: Boolean);
begin
  if Value then
    v := v or $200
  else
    v := v and not $200;
end;

function hMeta.GetOwnedObject: Boolean;
begin
  Result := False;
  if v and $400 <> 0 then
    Result := True;
end;

procedure hMeta.SetOwnedObject(const Value: Boolean);
begin
  if Value then
    v := v or $400
  else
    v := v and not $400;
end;

function hMeta.GetRemoveAction: TRemoveAction;
begin
  Result := TRemoveAction((v shr 11) and $3);
end;

procedure hMeta.SetRemoveAction(const Value: TRemoveAction);
begin
  v := (v and not $1800) or ((Ord(Value) and $3) shl 11);
end;

{$EndRegion}

{$Region 'TsgItemMeta'}

procedure TsgItemMeta.Init<T>(OnFree: TFreeProc);
begin
  TypeInfo := System.TypeInfo(T);
  h := hMeta.From(System.GetTypeKind(T), System.IsManagedType(T), System.HasWeakRef(T));
  ItemSize := sizeof(T);
  Self.OnFree := OnFree;
  InitMethods;
end;

procedure TsgItemMeta.Init<T>(Flags: TRegionFlagSet; RemoveAction: TRemoveAction;
  OnFree: TFreeProc);
begin
  TypeInfo := System.TypeInfo(T);
  h := hMeta.From(System.GetTypeKind(T), System.IsManagedType(T), System.HasWeakRef(T));
  ItemSize := sizeof(T);
  Self.OnFree := OnFree;
  if rfSegmented in Flags then
    h.SetSegmented(True);
  if rfRangeCheck in Flags then
    h.SetRangeCheck(True);
  if rfNotification in Flags then
    h.SetNotification(True);
  if rfOwnedObject in Flags then
    h.SetOwnedObject(True);
  h.RemoveAction := RemoveAction;
  InitMethods;
end;

procedure Assign1(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  PByte(Dest)^ := PByte(Value)^;
end;

procedure Assign2(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  PWord(Dest)^ := PWord(Value)^;
end;

procedure Assign4(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  PCardinal(Dest)^ := PCardinal(Value)^;
end;

procedure Assign8(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  PUInt64(Dest)^ := PUInt64(Value)^;
end;

procedure AssignItemValue(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  Move(Value^, Dest^, meta.ItemSize);
end;

procedure AssignManaged(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  System.CopyRecord(Dest, Value, meta.TypeInfo);
end;

procedure AssignVariant(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  PVariant(Dest)^ := PVariant(Value)^;
end;

procedure AssignMRef(meta: PsgItemMeta; Dest, Value: Pointer);
begin
  case meta.h.TypeKind of
    TTypeKind.tkUString: PString(Dest)^ := PString(Value)^;
    TTypeKind.tkDynArray: PBytes(Dest)^ := PBytes(Value)^;
    TTypeKind.tkInterface: PInterface(Dest)^ := PInterface(Value)^;
{$IF Defined(AUTOREFCOUNT)}
    TTypeKind.tkClass: PObject(Dest)^ := PObject(Value)^;
{$ENDIF}
    TTypeKind.tkLString: PRawByteString(Dest)^ := PRawByteString(Value)^;
{$IF not Defined(NEXTGEN)}
    TTypeKind.tkWString: PWideString(Dest)^ := PWideString(Value)^;
{$ENDIF}
  end;
end;

procedure UDFree(meta: PsgItemMeta; p: Pointer);
begin
  meta.OnFree(p);
end;

procedure FreeManaged(meta: PsgItemMeta; p: Pointer);
begin
  FinalizeRecord(p, meta.TypeInfo);
end;

procedure FreeMRef(meta: PsgItemMeta; p: Pointer);
begin
  case meta.h.TypeKind of
    TTypeKind.tkUString: PString(p)^ := '';
    TTypeKind.tkDynArray: PBytes(p)^ := nil;
    TTypeKind.tkInterface: PInterface(p)^ := nil;
{$IF Defined(AUTOREFCOUNT)}
    TTypeKind.tkClass: PObject(p)^ := nil;
{$ENDIF}
    TTypeKind.tkLString: PRawByteString(p)^ := '';
{$IF not Defined(NEXTGEN)}
    TTypeKind.tkWString: PWideString(p)^ := '';
{$ENDIF}
  end;
end;

procedure FreeVariant(meta: PsgItemMeta; p: Pointer);
begin
  PVariant(p)^ := 0;
end;

procedure TsgItemMeta.InitMethods;
begin
  if h.ManagedType then
  begin
    if (ItemSize = SizeOf(Pointer)) and not h.HasWeakRef and not (h.TypeKind in [tkRecord, tkMRecord]) then
    begin
      Self.AssignItem := AssignMRef;
      if Assigned(OnFree) then
        Self.FreeItem := UDFree
      else
        Self.FreeItem := FreeMRef;
    end
    else if h.TypeKind = TTypeKind.tkVariant then
    begin
      Self.AssignItem := AssignVariant;
      if Assigned(OnFree) then
        Self.FreeItem := UDFree
      else
        Self.FreeItem := FreeVariant;
    end
    else
    begin
      Self.AssignItem := AssignManaged;
      if Assigned(OnFree) then
        Self.FreeItem := UDFree
      else
        Self.FreeItem := FreeManaged;
    end;
  end
  else
  begin
    case ItemSize of
      0: raise EsgError.Create(EsgError.InvalidParameters);
      1: Self.AssignItem := Assign1;
      2: Self.AssignItem := Assign2;
      4: Self.AssignItem := Assign4;
      8: Self.AssignItem := Assign8;
      else Self.AssignItem := AssignItemValue;
    end;
    if Assigned(OnFree) then
      Self.FreeItem := UDFree
    else
      Self.FreeItem := nil;
  end;
end;

{$EndRegion}

{$Region 'TsgMeta'}

procedure TsgMeta.Init<T>(FreeItem: TFreeItem);
begin
  InitMethods;
end;

procedure TsgMeta.InitMethods;
begin
end;

{$EndRegion}

{$Region 'TsgItem'}

procedure TsgItem.Init<T>(const Region: TMemoryRegion; var Value: T);
begin
  Self.Region := @Region;
  if System.TypeInfo(T) <> Region.FMeta.TypeInfo then
    raise EsgError.Create(EsgError.IncompatibleDataType);
  Ptr := @Value;
end;

procedure TsgItem.Assign(const Value);
begin
  Region.AssignItem(Region.Meta, Ptr, @Value);
end;

procedure TsgItem.Free;
begin
  Region.FreeItem(Region.Meta, Ptr);
end;

{$EndRegion}

{$Region 'TMemSegment'}

class procedure TMemSegment.NewSegment(var s: PMemSegment; HeapSize: NativeUInt);
begin
  // Create a new memory segment
  GetMem(s, HeapSize);
  s.Init(HeapSize);
end;

class procedure TMemSegment.IncreaseHeapSize(var s: PMemSegment; NewHeapSize: NativeUInt);
var
  Offset: NativeUInt;
begin
  Check((s <> nil) and (NewHeapSize > s.GetHeapSize), 'IncreaseHeapSize error');
  Offset := NativeUInt(s.FreePtr) - NativeUInt(s);
  ReallocMem(s, NewHeapSize);
  // Increase memory segment size
  s.FreePtr := PByte(s) + Offset;
  s.TopMem := PByte(s) + NewHeapSize;
  FillChar(s.FreePtr^, s.GetFreeSize, 0);
end;

procedure TMemSegment.Init(HeapSize: NativeUInt);
begin
  Next := nil;
  FreePtr := PByte(@Self) + sizeof(TMemSegment);
  TopMem := PByte(@Self) + HeapSize;
  FillChar(FreePtr^, GetFreeSize, 0);
end;

function TMemSegment.Occupy(Size: NativeUInt): Pointer;
var
  p: PByte;
begin
  p := FreePtr + Size;
  // if there is not enough memory
  if p > TopMem then
    exit(nil);
  Result := FreePtr;
  FreePtr := p;
{$IFDEF DEBUG}
  CheckPointer(Result);
{$ENDIF}
end;

procedure TMemSegment.CheckPointer(Ptr: Pointer);
var
  lo: NativeUInt;
begin
  lo := NativeUInt(@Self) + sizeof(TMemSegment);
  Check(InRange(NativeUInt(Ptr), lo, NativeUInt(TopMem)));
end;

function TMemSegment.GetFreeSize: NativeUInt;
begin
{$IFDEF DEBUG}
  Assert(NativeUInt(TopMem) >= NativeUInt(FreePtr));
{$ENDIF}
  Result := TopMem - FreePtr;
end;

function TMemSegment.GetHeapRef: PByte;
begin
  Result := PByte(@Self) + sizeof(TMemSegment);
end;

function TMemSegment.GetHeapSize: NativeUInt;
begin
{$IFDEF DEBUG}
  Assert(NativeUInt(TopMem) >= NativeUInt(@Self));
{$ENDIF}
  Result := TopMem - PByte(@Self);
end;

function TMemSegment.GetOccupiedSize: NativeUInt;
begin
{$IFDEF DEBUG}
  Assert(NativeUInt(FreePtr) >= NativeUInt(GetHeapRef));
{$ENDIF}
  Result := FreePtr - GetHeapRef;
end;

{$EndRegion}

{$Region 'TMemoryRegion'}

procedure TMemoryRegion.Init(Meta: PsgItemMeta; BlockSize: TBlockSize);
begin
  FillChar(Self, sizeof(TMemoryRegion), 0);
  Self.FMeta := Meta^;
  Self.BlockSize := BlockSize;
  FArena := @GArena;
  SetLength(FRuns, 0);
  GrowHeap(1);
end;

procedure TMemoryRegion.OccupyIndex(Index: Integer);
var
  i, n: Integer;
  h: TRunHandle;
  r: TRun;
begin
  n := Index;
  for i := 0 to High(FRuns) do
  begin
    h := FRuns[i];
    r := FArena.GetRun(h);
    if n < r.Slots then
    begin
      if r.Occupied <= n then
        FArena.SetOccupied(h, n + 1);
      exit;
    end;
    Dec(n, r.Slots);
  end;
end;

procedure TMemoryRegion.UseModelArena;
begin
  FArena := @GArenaModel;
end;

procedure TMemoryRegion.SetCount(NewCount: Integer);
var
  i, cum: Integer;
  h: TRunHandle;
  r: TRun;
begin
  cum := 0;
  for i := 0 to High(FRuns) do
  begin
    h := FRuns[i];
    r := FArena.GetRun(h);
    if NewCount <= cum then
      FArena.SetOccupied(h, 0)
    else if NewCount >= cum + r.Slots then
      FArena.SetOccupied(h, r.Slots)
    else
      FArena.SetOccupied(h, NewCount - cum);
    Inc(cum, r.Slots);
  end;
  FCount := NewCount;
end;

function TMemoryRegion.Grow(NewCount: Integer): Integer;
begin
  Result := FCapacity;
  repeat
    if Result > 64 then
      Result := (Result * 3) div 2
    else
      Result := Result + 16;
    if Result < 0 then
      OutOfMemoryError;
  until Result >= NewCount;
end;

procedure TMemoryRegion.GrowHeap(NewCount: Integer);
var
  h: TRunHandle;
  slots: Integer;
begin
  if NewCount <= FCapacity then exit;
  slots := Grow(NewCount);
  h := FArena.AllocRun(@FMeta, slots);
  SetLength(FRuns, Length(FRuns) + 1);
  FRuns[High(FRuns)] := h;
  Inc(FCapacity, FArena.GetRun(h).Slots);
end;

function TMemoryRegion.AllocSlots(N: Integer): Pointer;
var
  h: TRunHandle;
  r: TRun;
  slots: Integer;
begin
  if N <= 0 then
    raise EsgError.Create(EsgError.InvalidSize);
  if Length(FRuns) = 0 then
    GrowHeap(N);
  h := FRuns[High(FRuns)];
  r := FArena.GetRun(h);
  if r.Occupied + N > r.Slots then
  begin
    slots := N;
    if slots < FCapacity then
      slots := FCapacity;
    h := FArena.AllocRun(@FMeta, slots);
    SetLength(FRuns, Length(FRuns) + 1);
    FRuns[High(FRuns)] := h;
    r := FArena.GetRun(h);
  end;
  Result := PByte(NativeUInt(r.Base) + NativeUInt(r.Occupied) * NativeUInt(FMeta.ItemSize));
  FArena.SetOccupied(h, r.Occupied + N);
  Inc(FCount, N);
end;

procedure TMemoryRegion.FreeItems;
var
  i, j: Integer;
  r: TRun;
  p: PByte;
begin
  for i := 0 to High(FRuns) do
  begin
    r := FArena.GetRun(FRuns[i]);
    p := PByte(r.Base);
    for j := 0 to r.Occupied - 1 do
    begin
      FreeItem(@FMeta, p);
      p := PByte(NativeUInt(p) + NativeUInt(FMeta.ItemSize));
    end;
  end;
end;

procedure TMemoryRegion.Free;
begin
  if FTemporary <> nil then
  begin
    FreeMem(FTemporary);
    FTemporary := nil;
  end;
  Clear;
  SetLength(FRuns, 0);
  FCapacity := 0;
end;

procedure TMemoryRegion.Clear;
var
  i: Integer;
begin
  // Clear managed fields
  if Assigned(FreeItem) then
    FreeItems;
  // Runs stay allocated until the arena is reset; only their occupancy changes.
  for i := 0 to High(FRuns) do
    FArena.SetOccupied(FRuns[i], 0);
  FCount := 0;
end;

function TMemoryRegion.Valid: Boolean;
begin
  Result := FMeta.h.Valid;
end;

function TMemoryRegion.IncreaseCapacity(NewCount: Integer): Pointer;
begin
  GrowHeap(NewCount);
  if Length(FRuns) = 0 then
    Result := nil
  else
    Result := FArena.GetRun(FRuns[0]).Base;
end;

function TMemoryRegion.IncreaseAndAlloc(NewCount: Integer): Pointer;
var
  Old, Size: Integer;
begin
  Old := Capacity;
  Result := IncreaseCapacity(NewCount);
  Size := (Capacity - Old) * Integer(FMeta.ItemSize);
  Alloc(Size);
end;

function TMemoryRegion.Alloc(Size: Integer): Pointer;
begin
  Check(Valid and (Size mod FMeta.ItemSize = 0));
  Result := AllocSlots(Size div FMeta.ItemSize);
end;

function TMemoryRegion.GetItemPtr(Index: Integer): Pointer;
var
  i, n: Integer;
  r: TRun;
begin
  n := Index;
  for i := 0 to High(FRuns) do
  begin
    r := FArena.GetRun(FRuns[i]);
    if n < r.Slots then
      exit(PByte(NativeUInt(r.Base) + NativeUInt(n) * NativeUInt(FMeta.ItemSize)));
    Dec(n, r.Slots);
  end;
  Result := nil;
end;

function TMemoryRegion.RunCount: Integer;
begin
  Result := Length(FRuns);
end;

function TMemoryRegion.GetItems: PByte;
begin
  if Length(FRuns) > 1 then
    raise EsgError.Create(EsgError.InvalidParameters);
  if Length(FRuns) = 0 then
    Result := nil
  else
    Result := PByte(FArena.GetRun(FRuns[0]).Base);
end;

function TMemoryRegion.GetMeta: PsgItemMeta;
begin
  Result := @FMeta;
end;

function TMemoryRegion.GetTemporary: Pointer;
begin
  if FTemporary = nil then
  begin
    FTemporary := AllocMem(ItemSize);
    FillChar(FTemporary^, ItemSize, 0);
  end;
  Result := FTemporary;
end;

{$EndRegion}

{$Region 'TUnbrokenRegion'}

procedure TUnbrokenRegion.Init(Meta: PsgItemMeta; BlockSize: Cardinal);
begin
  FRegion.Init(Meta, BlockSize);
end;

procedure TUnbrokenRegion.InitByCount(Meta: PsgItemMeta; Count: Cardinal);
var
  BlockSize: Cardinal;
begin
  BlockSize := Meta.ItemSize * Count + 1;
  FRegion.Init(Meta, BlockSize);
  SetCount(Count);
end;

procedure TUnbrokenRegion.Free;
begin
  FRegion.Free;
end;

procedure TUnbrokenRegion.Clear;
begin
  FRegion.Clear;
end;

function TUnbrokenRegion.GetRegion: PMemoryRegion;
begin
  Result := @FRegion;
end;

procedure TUnbrokenRegion.SetCount(NewCount: Integer);
begin
  while FRegion.FCount < NewCount do
    FRegion.Alloc(ItemSize);
  if NewCount < FRegion.FCount then
    FRegion.SetCount(NewCount);
end;

function TUnbrokenRegion.AddItem: PByte;
begin
  Result := FRegion.Alloc(ItemSize);
end;

procedure TUnbrokenRegion.Insert(Index: Integer; const Value);
var
  i: Integer;
begin
  CheckIndex(Index, Count + 1);
  AddItem;
  for i := FRegion.FCount - 1 downto Index + 1 do
    FRegion.AssignItem(@FRegion.FMeta, FRegion.GetItemPtr(i), FRegion.GetItemPtr(i - 1));
  FRegion.AssignItem(@FRegion.FMeta, FRegion.GetItemPtr(Index), @Value);
end;

procedure TUnbrokenRegion.Delete(Index: Integer);
var
  i: Integer;
begin
  CheckIndex(Index, FRegion.FCount);
  for i := Index to FRegion.FCount - 2 do
    FRegion.AssignItem(@FRegion.FMeta, FRegion.GetItemPtr(i), FRegion.GetItemPtr(i + 1));
  FRegion.SetCount(FRegion.FCount - 1);
end;

procedure TUnbrokenRegion.Exchange(Index1, Index2: Integer);
var
  tmp: Pointer;
  p1, p2: Pointer;
begin
  p1 := FRegion.GetItemPtr(Index1);
  p2 := FRegion.GetItemPtr(Index2);
  tmp := AllocMem(FRegion.ItemSize);
  try
    FRegion.AssignItem(@FRegion.FMeta, tmp, p1);
    FRegion.AssignItem(@FRegion.FMeta, p1, p2);
    FRegion.AssignItem(@FRegion.FMeta, p2, tmp);
  finally
    FreeMem(tmp);
  end;
end;

procedure TUnbrokenRegion.CopyFrom(const Region: PUnbrokenRegion;
  Index, Cnt: Integer);
var
  Dest, Value: PByte;
begin
  while Cnt > 0 do
  begin
    Value := Region.GetItemPtr(Index);
    Dest := AddItem;
    FRegion.AssignItem(@FRegion.FMeta, Dest, Value);
    Dec(Cnt);
  end;
end;

function TUnbrokenRegion.GetCount: Integer;
begin
  Result := FRegion.FCount;
end;

function TUnbrokenRegion.GetItems: PByte;
begin
  Result := FRegion.GetItems;
end;

function TUnbrokenRegion.GetItemPtr(Index: Integer): Pointer;
begin
  CheckIndex(Index, FRegion.FCount);
  Result := FRegion.GetItemPtr(Index);
end;

function TUnbrokenRegion.NextItem(Item: Pointer): Pointer;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to FRegion.FCount - 1 do
    if FRegion.GetItemPtr(i) = Item then
    begin
      if i + 1 < FRegion.FCount then
        Result := FRegion.GetItemPtr(i + 1);
      exit;
    end;
end;

function TUnbrokenRegion.GetMeta: PsgItemMeta;
begin
  Result := @FRegion.FMeta;
end;

procedure TUnbrokenRegion.AssignItem(Dest, Src: Pointer);
begin
  FRegion.AssignItem(@FRegion.FMeta, Dest, Src);
end;

function TUnbrokenRegion.RunCount: Integer;
begin
  Result := FRegion.RunCount;
end;

{$EndRegion}

{$Region 'TSegmentedRegion'}

procedure TSegmentedRegion.Init(Meta: PsgItemMeta; BlockSize: Cardinal);
begin
  FRegion.Init(Meta, BlockSize);
end;

procedure TSegmentedRegion.Free;
begin
  FRegion.Free;
end;

function TSegmentedRegion.AddItem: Pointer;
begin
  Result := FRegion.Alloc(ItemSize);
end;

function TSegmentedRegion.GetRegion: PMemoryRegion;
begin
  Result := @FRegion;
end;

function TSegmentedRegion.GetCapacity: Integer;
begin
  Result := FRegion.Capacity;
end;

function TSegmentedRegion.GetCount: Integer;
begin
  Result := FRegion.FCount;
end;

procedure TSegmentedRegion.Dispose(Items: Pointer; Count: Cardinal);
begin

end;

function TSegmentedRegion.GetItemPtr(Index: Integer): Pointer;
begin
  Result := FRegion.GetItemPtr(Index);
end;

function TSegmentedRegion.GetMeta: PsgItemMeta;
begin
  Result := @FRegion.FMeta;
end;

procedure TSegmentedRegion.AssignItem(Dest, Src: Pointer);
begin
  FRegion.AssignItem(@FRegion.FMeta, Dest, Src);
end;

{$EndRegion}

{$Region 'TRegionItems'}

procedure TRegionItems.Init;
begin
  root := nil;
end;

procedure TRegionItems.Add(p: PRegionItem);
begin
  p.Next := root;
  root := p;
end;

function TRegionItems.Remove: PRegionItem;
var
  p: PRegionItem;
begin
  p := root;
  root := p.Next;
  p.Next := nil;
  Result := p;
end;

function TRegionItems.Empty: Boolean;
begin
  Result := root = nil;
end;

{$EndRegion}

{$Region 'THeapPool'}

procedure FreeRegion(Ptr: Pointer);
var
  Item: PRegionItem;
begin
  Item := PRegionItem(Ptr);
  Item.r.Free;
end;

constructor THeapPool.Create(BlockSize: Word);
begin
  inherited Create;
  FBlockSize := BlockSize;
  New(FRegions);
  FRegions.Init(@TsgContext.MemoryRegionMeta, BlockSize);
  FRealesed.Init;
end;

destructor THeapPool.Destroy;
begin
  if FRegions <> nil then
  begin
    FRegions.Free;
    Dispose(FRegions);
    FRegions := nil;
  end;
  inherited;
end;

function THeapPool.CreateUnbrokenRegion(Meta: PsgItemMeta): PUnbrokenRegion;
begin
  Meta.h.SetSegmented(False);
{$IFDEF DEBUG}
  Assert(sizeof(TUnbrokenRegion) = sizeof(TMemoryRegion));
{$ENDIF}
  Result := PUnbrokenRegion(FindOrCreateRegion(Meta));
end;

function THeapPool.CreateRegion(Meta: PsgItemMeta): PSegmentedRegion;
begin
  Meta.h.SetSegmented(True);
{$IFDEF DEBUG}
  Assert(sizeof(TSegmentedRegion) = sizeof(TMemoryRegion), '');
{$ENDIF}
  Result := PSegmentedRegion(FindOrCreateRegion(Meta));
end;

function THeapPool.FindOrCreateRegion(Meta: PsgItemMeta): PMemoryRegion;
var
  p: PRegionItem;
begin
  if not FRealesed.Empty then
    p := FRealesed.Remove
  else
    p := FRegions.Alloc(sizeof(TMemoryRegion));
  p.r.Init(Meta, FBlockSize);
  Result := @p.r;
end;

procedure THeapPool.Release(r: PMemoryRegion);
begin
  try
    r.Free;
  except
  end;
end;

{$EndRegion}

{$Region 'TSegmentPool and TArena'}

procedure TSegmentPool.Init(BlockSize: NativeUInt);
begin
  FBlockSize := BlockSize;
  FFree := nil;
end;

function TSegmentPool.Acquire(Size: NativeUInt): Pointer;
var
  n: NativeUInt;
  p: PByte;
begin
  p := PByte(FFree);
  while p <> nil do
  begin
    if PNativeUInt(PByte(NativeUInt(p) - SizeOf(NativeUInt)))^ >= Size then
    begin
      FFree := PPointer(p)^;
      Result := p;
      exit;
    end;
    p := PPointer(p)^;
  end;
  if Size > FBlockSize then
    n := Size
  else
    n := FBlockSize;
  GetMem(p, n + SizeOf(NativeUInt));
  PNativeUInt(p)^ := n;
  Result := p + SizeOf(NativeUInt);
end;

procedure TSegmentPool.Release(P: Pointer);
begin
  if P = nil then exit;
  PPointer(P)^ := FFree;
  FFree := P;
end;

procedure TSegmentPool.Free;
var
  p: Pointer;
begin
  while FFree <> nil do
  begin
    p := FFree;
    FFree := PPointer(FFree)^;
    FreeMem(Pointer(NativeUInt(p) - SizeOf(NativeUInt)));
  end;
  FBlockSize := 0;
end;

const
  RunSlots = 256;

procedure TArena.Init(Pool: PSegmentPool);
begin
  FPool := Pool;
  SetLength(FRuns, 0);
  SetLength(FBlocks, 0);
  FCur := nil;
  FLimit := nil;
end;

procedure TArena.NewBlock(Need: NativeUInt);
var
  sz: NativeUInt;
  p: Pointer;
begin
  if Need > FPool.BlockSize then
    sz := Need
  else
    sz := FPool.BlockSize;
  p := FPool.Acquire(sz);
  if p = nil then
    raise EsgError.Create(EsgError.NotEnoughMemory);
  FillChar(p^, sz, 0);
  SetLength(FBlocks, Length(FBlocks) + 1);
  FBlocks[High(FBlocks)] := p;
  FCur := PByte(p);
  FLimit := PByte(NativeUInt(p) + sz);
end;

function TArena.AllocRun(Meta: PsgItemMeta; Slots: Integer): TRunHandle;
var
  aligned: Integer;
  size: NativeUInt;
begin
  if (Meta = nil) or (Slots <= 0) then
    raise EsgError.Create(EsgError.InvalidParameters);
  aligned := ((Slots + RunSlots - 1) div RunSlots) * RunSlots;
  size := NativeUInt(aligned) * NativeUInt(Meta.ItemSize);
  if (FCur = nil) or (NativeUInt(FCur) + size > NativeUInt(FLimit)) then
    NewBlock(size);
  Result := Length(FRuns);
  SetLength(FRuns, Result + 1);
  FRuns[Result].Base := FCur;
  FRuns[Result].Slots := aligned;
  FRuns[Result].Occupied := 0;
  FRuns[Result].Meta := Meta^;
  FCur := PByte(NativeUInt(FCur) + size);
end;

function TArena.GetRun(Handle: TRunHandle): TRun;
begin
  Check((Handle >= 0) and (Handle < Length(FRuns)));
  Result := FRuns[Handle];
end;

procedure TArena.SetOccupied(Handle: TRunHandle; Count: Integer);
begin
  Check((Handle >= 0) and (Handle < Length(FRuns)));
  FRuns[Handle].Occupied := Count;
end;

function TArena.RunCount: Integer;
begin
  Result := Length(FRuns);
end;

procedure TArena.CopyValue(Src, Dst: Pointer; Meta: PsgItemMeta);
begin
  if (Src = nil) or (Dst = nil) or (Meta = nil) then
    raise EsgError.Create(EsgError.InvalidParameters);
  Meta.AssignItem(Meta, Dst, Src);
end;

procedure TArena.Reset;
var
  i, j: Integer;
  meta: PsgItemMeta;
  p: PByte;
begin
  for i := 0 to High(FRuns) do
  begin
    meta := @FRuns[i].Meta;
    if Assigned(meta.FreeItem) then
    begin
      p := PByte(FRuns[i].Base);
      for j := 0 to FRuns[i].Occupied - 1 do
      begin
        meta.FreeItem(meta, p);
        p := PByte(NativeUInt(p) + NativeUInt(meta.ItemSize));
      end;
    end;
  end;
  for i := 0 to High(FBlocks) do
    FPool.Release(FBlocks[i]);
  SetLength(FBlocks, 0);
  SetLength(FRuns, 0);
  FCur := nil;
  FLimit := nil;
end;

procedure TArena.Free;
begin
  Reset;
end;

{$EndRegion}

{$Region 'TsgMemoryManager'}

class function TsgMemoryManager.BlockSize(Size: NativeUInt): NativeUInt;
begin
  Size := (Size + MinSize - 1) and not NativeUInt(MinSize - 1);
  if Size < MinSize then
    Size := MinSize;
  Result := Size;
end;

procedure TsgMemoryManager.Init(Heap: Pointer; HeapSize: NativeUInt);
begin
  if Heap = nil then
    raise EsgError.Create(EsgError.InvalidParameters);
  Avail := Heap;
  Avail.Next := nil;
  HeapSize := (HeapSize + 3) and not 3;
  Avail.Size := HeapSize;
  Self.Heap := Heap;
  TopMemory := Pointer(NativeUInt(Heap) + HeapSize);
{$IFDEF DEBUG}
  var p := PsgFreeBlock(Heap);
  Assert(p.Next = nil);
  Assert(p.Size = HeapSize);
  var a := PsgFreeBlock(@Avail);
  var b := a.Next;
  Assert(b = p);
  Assert(b.Size = HeapSize);
{$ENDIF}
end;

function TsgMemoryManager.Alloc(Size: NativeUInt): Pointer;
var
  p, q: PsgFreeBlock;
  sz: NativeUInt;
begin
{$IFDEF DEBUG}
  Assert(Avail <> nil);
{$ENDIF}
  if Size = 0 then
    raise EsgError.Create(EsgError.InvalidSize);
  Size := BlockSize(Size);
  p := PsgFreeBlock(@Avail);
  repeat
    q := p.Next;
    if q = nil then exit(nil);
    if Size > q.Size then
    begin
      p := q;
      continue;
    end;
    // An exact match, or the remainder is too small for a free-block header:
    // give the whole block away.
    if (Size = q.Size) or (q.Size - Size < MinSize) then
    begin
      p.Next := q.Next;
      exit(q);
    end;
    // Split the block: [q, q + Size) is returned, the rest stays free.
    Result := q;
    sz := q.Size - Size;
    p.Next := PsgFreeBlock(PByte(q) + Size);
    p := p.Next;
    p.Next := q.Next;
    p.Size := sz;
    exit;
  until False;
end;

function TsgMemoryManager.Realloc(Ptr: Pointer;
  OldSize, Size: NativeUInt): Pointer;
var
  OldBlock, NewBlock, delta: NativeUInt;
  p, q, n: PsgFreeBlock;
begin
  OldBlock := BlockSize(OldSize);
  NewBlock := BlockSize(Size);
  if OldBlock >= NewBlock then
    raise EsgError.Create(EsgError.InvalidSize);
  delta := NewBlock - OldBlock;
  p := PsgFreeBlock(@Avail);
  n := nil;
  // Try to grow in place: the free block must start right after the old one.
  repeat
    q := p.Next;
    if q = nil then
      break;
    if NativeUInt(q) = NativeUInt(Ptr) + OldBlock then
    begin
      if q.Size >= delta then
      begin
        if q.Size = delta then
          p.Next := q.Next
        else if q.Size - delta >= MinSize then
        begin
          // Leave a free tail after the grown block.
          p.Next := PsgFreeBlock(PByte(q) + delta);
          p := p.Next;
          p.Next := q.Next;
          p.Size := q.Size - delta;
        end
        else
          // The remainder is too small for a header: take the whole block.
          p.Next := q.Next;
        FillChar(PByte(Ptr)[OldSize], Size - OldSize, 0);
        exit(Ptr);
      end;
      // The adjacent block is too small: fall back to relocation.
    end;
    // Remember the first free block big enough for a relocation.
    if (n = nil) and (q.Size >= NewBlock) then
      n := p;
    p := q;
  until False;
  // Could not grow in place: allocate a new block and copy the data.
  if n = nil then
    exit(nil);
  q := n.Next;
  if q.Size - NewBlock >= MinSize then
  begin
    n.Next := PsgFreeBlock(PByte(q) + NewBlock);
    n := n.Next;
    n.Next := q.Next;
    n.Size := q.Size - NewBlock;
  end
  else
    n.Next := q.Next;
  Move(Ptr^, q^, OldSize);
  FreeMem(Ptr, OldSize);
  FillChar(PByte(q)[OldSize], Size - OldSize, 0);
  Result := q;
end;

procedure TsgMemoryManager.FreeMem(Ptr: Pointer; Size: NativeUInt);
var
  p, q, r: PsgFreeBlock;

  // Merge curr with the free block that follows it in memory.
  procedure CheckTop(prev, curr: PsgFreeBlock);
  var
    r: PsgFreeBlock;
    a, b: NativeUInt;
  begin
    Assert(prev.Next = curr);
    r := curr.Next;
    a := NativeUInt(PByte(curr) + curr.Size);
    b := NativeUInt(r);
    if (r <> nil) and (a = b) then
    begin
      // Merge two blocks into one.
      curr.Next := r.Next;
      Inc(curr.Size, r.Size);
    end;
  end;

  // Merge curr with the free block that precedes it in memory.
  procedure CheckBottom(prev, curr: PsgFreeBlock);
  var
    a, b: NativeUInt;
  begin
    Assert(prev.Next = curr);
    a := NativeUInt(PByte(prev) + prev.Size); // end of the previous block
    b := NativeUInt(curr);                    // start of the freed block
    if a = b then
    begin
      // Merge two blocks into one.
      prev.Next := curr.Next;
      Inc(prev.Size, curr.Size);
    end;
  end;

begin
  if Size = 0 then
    raise EsgError.Create(EsgError.InvalidSize);
  q := Ptr;
  p := PsgFreeBlock(@Avail);
  repeat
    r := p.Next;
    if (r = nil) or (NativeUInt(q) <= NativeUInt(r)) then
    begin
      // Insert into the address-ordered list of free blocks.
      q.Size := BlockSize(Size);
      q.Next := r;
      p.Next := q;
      break;
    end;
    p := r;
  until False;
  CheckTop(p, q);
  if p <> PsgFreeBlock(@Avail) then
    CheckBottom(p, q);
end;

procedure TsgMemoryManager.Dealloc(Ptr: Pointer; Size: NativeUInt);
begin
  if (Ptr = nil) or
     (NativeUInt(Ptr) < NativeUInt(Heap)) or
     (NativeUInt(Ptr) > NativeUInt(TopMemory)) then
    raise EsgError.Create(EsgError.InvalidPointer);
  FreeMem(Ptr, Size);
end;

{$EndRegion}

{$Region 'TsgContext'}

constructor TsgContext.Create;
begin
  inherited;
  FHeapPool := THeapPool.Create;
end;

destructor TsgContext.Destroy;
begin
  ClearHeapPool;
  inherited;
end;

class procedure TsgContext.InitMetadata;
begin
  if FPointerMeta.TypeInfo <> nil then exit;
  PointerMeta.Init<Pointer>;
  MemoryRegionMeta.Init<TMemoryRegion>([rfSegmented],
    TRemoveAction.HoldValue, FreeRegion);
end;

function TsgContext.CreateRegion(Meta: PsgItemMeta): PSegmentedRegion;
begin
  Result := FHeapPool.CreateRegion(Meta);
end;

function TsgContext.CreateUnbrokenRegion(Meta: PsgItemMeta): PUnbrokenRegion;
begin
  Result := FHeapPool.CreateUnbrokenRegion(Meta);
end;

procedure TsgContext.ClearHeapPool;
begin
  FreeAndNil(FHeapPool);
end;

function TsgContext.GetHeapPool: THeapPool;
begin
  if FHeapPool = nil then
    FHeapPool := THeapPool.Create;
  Result := FHeapPool;
end;

procedure TsgContext.Release(r: PMemoryRegion);
begin

end;

function TsgContext.TempArena: PArena;
begin
  Result := @GArena;
end;

function TsgContext.ModelArena: PArena;
begin
  Result := @GArenaModel;
end;

procedure TsgContext.ResetTempArena;
begin
  GArena.Reset;
end;

{$EndRegion}

initialization
  GArenaPool.Init(1024 * 1024);
  GArena.Init(@GArenaPool);
  GArenaModelPool.Init(1024 * 1024);
  GArenaModel.Init(@GArenaModelPool);

finalization
  GArena.Free;
  GArenaPool.Free;
  GArenaModel.Free;
  GArenaModelPool.Free;

end.

